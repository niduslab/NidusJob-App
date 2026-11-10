import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:nidusjob_mobile/src/const/app_colors.dart';
import 'package:nidusjob_mobile/src/const/app_text.dart';
import 'package:nidusjob_mobile/src/const/app_tokens.dart';
import 'package:nidusjob_mobile/src/features/notifications/model/notification_preferences_model.dart';
import 'package:nidusjob_mobile/src/features/notifications/provider/notification_preferences_provider.dart';
import 'package:nidusjob_mobile/src/utils/snack_utils.dart';
import 'package:nidusjob_mobile/src/widgets/app_blocks.dart';
import 'package:nidusjob_mobile/src/widgets/app_header.dart';
import 'package:nidusjob_mobile/src/widgets/app_states.dart';

class NotificationSettingsView extends ConsumerStatefulWidget {
  static const routePath = '/settings/notifications';

  const NotificationSettingsView({super.key});

  @override
  ConsumerState<NotificationSettingsView> createState() =>
      _NotificationSettingsViewState();
}

class _NotificationSettingsViewState
    extends ConsumerState<NotificationSettingsView> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) ref.read(notificationPreferencesProvider.notifier).refresh();
    });
  }

  Future<void> _save(NotificationPreferencesModel prefs) async {
    final err =
        await ref.read(notificationPreferencesProvider.notifier).save(prefs);
    if (err != null && mounted) context.showErrorSnackBar(err);
  }

  Future<void> _pickTime({
    required NotificationPreferencesModel prefs,
    required bool isStart,
  }) async {
    final current = isStart ? prefs.quietHoursStart : prefs.quietHoursEnd;
    final initial = _parseTimeStr(current) ?? TimeOfDay.now();
    final picked = await showTimePicker(context: context, initialTime: initial);
    if (picked == null || !mounted) return;
    final str = _timeOfDayToStr(picked);
    final updated = isStart
        ? prefs.copyWith(quietHoursStart: str)
        : prefs.copyWith(quietHoursEnd: str);
    await _save(updated);
  }

  @override
  Widget build(BuildContext context) {
    final asyncPrefs = ref.watch(notificationPreferencesProvider);
    void retry() =>
        ref.read(notificationPreferencesProvider.notifier).refresh();

    return Scaffold(
      backgroundColor: AppColors.canvas,
      appBar: const AppHeader(title: 'Notification settings', showBell: false),
      body: asyncPrefs.when(
        loading: () => const _SettingsSkeleton(),
        error: (err, _) => AppErrorState(message: err.toString(), onRetry: retry),
        data: (prefs) {
          if (prefs == null) {
            return AppErrorState(
              message: "We couldn't load your notification settings. "
                  'Check your connection and try again.',
              onRetry: retry,
            );
          }
          return _buildContent(prefs);
        },
      ),
    );
  }

  Widget _buildContent(NotificationPreferencesModel prefs) {
    return ListView(
      padding: EdgeInsets.fromLTRB(AppSpacing.s16, AppSpacing.s16,
          AppSpacing.s16, AppSpacing.s32 + MediaQuery.paddingOf(context).bottom),
      children: [
        // ── Channels ──────────────────────────────────────────────────────
        const _SectionLabel('Channels'),
        _Card(children: [
          _ToggleTile(
            icon: Icons.email_outlined,
            label: 'Email notifications',
            subtitle: 'Get updates by email',
            value: prefs.receiveEmailNotifications,
            onChanged: (v) =>
                _save(prefs.copyWith(receiveEmailNotifications: v)),
          ),
          const Divider(height: 1, indent: _kTileIndent),
          _ToggleTile(
            icon: Icons.notifications_outlined,
            label: 'Push notifications',
            subtitle: 'Get alerts on this phone',
            value: prefs.receivePushNotifications,
            onChanged: (v) =>
                _save(prefs.copyWith(receivePushNotifications: v)),
          ),
        ]),
        const SizedBox(height: AppSpacing.s24),

        // ── Notification types ────────────────────────────────────────────
        const _SectionLabel('Notification types'),
        _Card(
          children: [
            for (final (i, t) in _typesFor(prefs).indexed) ...[
              if (i != 0) const Divider(height: 1, indent: _kTileIndent),
              _ToggleTile(
                icon: t.icon,
                label: t.label,
                value: prefs.isTypeEnabled(t.type),
                onChanged: (_) => _save(prefs.toggleType(t.type)),
              ),
            ],
          ],
        ),
        const SizedBox(height: AppSpacing.s24),

        // ── Quiet hours ───────────────────────────────────────────────────
        const _SectionLabel('Quiet hours'),
        _Card(children: [
          _ToggleTile(
            icon: Icons.bedtime_outlined,
            label: 'Quiet hours',
            subtitle: 'Pause notifications during set hours',
            value: prefs.quietHoursEnabled,
            onChanged: (v) {
              var updated = prefs.copyWith(quietHoursEnabled: v);
              if (v && updated.quietHoursStart == null) {
                updated = updated.copyWith(
                  quietHoursStart: '22:00:00',
                  quietHoursEnd: '07:00:00',
                );
              }
              _save(updated);
            },
          ),
          if (prefs.quietHoursEnabled) ...[
            const Divider(height: 1, indent: _kTileIndent),
            _TimeTile(
              icon: Icons.nights_stay_outlined,
              label: 'Start time',
              time: prefs.quietHoursStart,
              onTap: () => _pickTime(prefs: prefs, isStart: true),
            ),
            const Divider(height: 1, indent: _kTileIndent),
            _TimeTile(
              icon: Icons.wb_sunny_outlined,
              label: 'End time',
              time: prefs.quietHoursEnd,
              onTap: () => _pickTime(prefs: prefs, isStart: false),
            ),
          ],
        ]),
      ],
    );
  }
}

/// Row text start inside a card (padding + 40px tile + gap).
const double _kTileIndent = AppSpacing.s16 + 40 + AppSpacing.s16;

// ── Notification type definitions ─────────────────────────────────────────────

class _NotifType {
  final String type;
  final String label;
  final IconData icon;
  const _NotifType(this.type, this.label, this.icon);
}

/// The types to show: the server's role-based list (same as the web) when
/// it sent one, otherwise the job-seeker list below.
List<_NotifType> _typesFor(NotificationPreferencesModel prefs) {
  if (prefs.availableTypes.isEmpty) return _fallbackTypes;
  return [
    for (final t in prefs.availableTypes)
      _NotifType(t.value, _sentenceCase(t.label), _iconFor(t.value)),
  ];
}

IconData _iconFor(String type) {
  for (final t in _fallbackTypes) {
    if (t.type == type) return t.icon;
  }
  if (type.startsWith('job_interview_invitation')) return Icons.event_outlined;
  if (type.startsWith('support_ticket')) return Icons.support_agent_rounded;
  return switch (type) {
    'new_job_match' || 'job_alert' => Icons.work_outline_rounded,
    'plan_expiry' => Icons.workspace_premium_outlined,
    'new_message' || 'message' => Icons.chat_bubble_outline_rounded,
    _ => Icons.notifications_none_rounded,
  };
}

/// "Application Status Update" → "Application status update"; words in
/// capitals ("ATS", "CV") stay as they are.
String _sentenceCase(String s) {
  final words = s.replaceAll('_', ' ').trim().split(RegExp(r'\s+'));
  return [
    for (final (i, w) in words.indexed)
      if (w.isEmpty)
        w
      else if (i == 0)
        '${w[0].toUpperCase()}${w.length > 1 && w != w.toUpperCase() ? w.substring(1).toLowerCase() : w.substring(1)}'
      else if (w.length > 1 && w == w.toUpperCase())
        w
      else
        w.toLowerCase(),
  ].join(' ');
}

/// Job-seeker types, used only when the server sends no list. (No
/// "New applicant": that one is for employers.)
const _fallbackTypes = [
  _NotifType('application_status_update', 'Application updates',
      Icons.assignment_turned_in_outlined),
  _NotifType(
      'application_accepted', 'Application accepted', Icons.check_circle_outline),
  _NotifType('application_rejected', 'Application rejected',
      Icons.cancel_outlined),
  _NotifType('interview_scheduled_notification', 'Interview scheduled',
      Icons.event_outlined),
  _NotifType('job_deadline_reminder', 'Deadline reminders',
      Icons.access_time_outlined),
  _NotifType('job_closed', 'Job closed', Icons.work_off_outlined),
  _NotifType('recommended_job', 'Job recommendations',
      Icons.recommend_outlined),
  _NotifType('profile_viewed', 'Profile views', Icons.visibility_outlined),
  _NotifType(
      'discount_coupon', 'Offers & discounts', Icons.local_offer_outlined),
];

// ── Helpers ───────────────────────────────────────────────────────────────────

TimeOfDay? _parseTimeStr(String? time) {
  if (time == null) return null;
  final parts = time.split(':');
  if (parts.length < 2) return null;
  return TimeOfDay(
    hour: int.tryParse(parts[0]) ?? 0,
    minute: int.tryParse(parts[1]) ?? 0,
  );
}

String _timeOfDayToStr(TimeOfDay t) =>
    '${t.hour.toString().padLeft(2, '0')}:${t.minute.toString().padLeft(2, '0')}:00';

String _formatTimeStr(String? time) {
  final tod = _parseTimeStr(time);
  if (tod == null) return '--:--';
  final hour = tod.hour > 12
      ? tod.hour - 12
      : (tod.hour == 0 ? 12 : tod.hour);
  final period = tod.hour >= 12 ? 'PM' : 'AM';
  return '$hour:${tod.minute.toString().padLeft(2, '0')} $period';
}

// ── Reusable widgets ─────────────────────────────────────────────────────────

/// Tiny uppercase eyebrow above a card (`micro`, the one place for caps).
class _SectionLabel extends StatelessWidget {
  final String text;
  const _SectionLabel(this.text);

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(left: AppSpacing.s4, bottom: AppSpacing.s8),
      child: Text(
        text.toUpperCase(),
        style: AppText.micro.copyWith(letterSpacing: 0.6),
      ),
    );
  }
}

class _Card extends StatelessWidget {
  final List<Widget> children;
  const _Card({required this.children});

  @override
  Widget build(BuildContext context) {
    return AppCard(
      padding: null,
      child: Column(mainAxisSize: MainAxisSize.min, children: children),
    );
  }
}

class _ToggleTile extends StatelessWidget {
  final IconData icon;
  final String label;
  final String? subtitle;
  final bool value;
  final ValueChanged<bool> onChanged;

  const _ToggleTile({
    required this.icon,
    required this.label,
    this.subtitle,
    required this.value,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    return ListTile(
      contentPadding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.s16, vertical: 2),
      onTap: () => onChanged(!value),
      leading: AppIconTile(icon),
      title: Text(
        label,
        style: AppText.body.copyWith(
          color: AppColors.title,
          fontWeight: FontWeight.w500,
        ),
      ),
      subtitle: subtitle != null ? Text(subtitle!, style: AppText.caption) : null,
      trailing: Switch(value: value, onChanged: onChanged),
    );
  }
}

class _TimeTile extends StatelessWidget {
  final IconData icon;
  final String label;
  final String? time;
  final VoidCallback onTap;

  const _TimeTile({
    required this.icon,
    required this.label,
    required this.time,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return ListTile(
      contentPadding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.s16, vertical: 2),
      onTap: onTap,
      leading: AppIconTile(icon),
      title: Text(
        label,
        style: AppText.body.copyWith(
          color: AppColors.title,
          fontWeight: FontWeight.w500,
        ),
      ),
      trailing: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            _formatTimeStr(time),
            style: AppText.label.copyWith(
              color: AppColors.brand700,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(width: AppSpacing.s4),
          const Icon(Icons.chevron_right_rounded,
              size: 20, color: AppColors.muted),
        ],
      ),
    );
  }
}

/// Placeholder cards while the preferences load.
class _SettingsSkeleton extends StatelessWidget {
  const _SettingsSkeleton();

  @override
  Widget build(BuildContext context) {
    Widget row() => const Padding(
          padding: EdgeInsets.all(AppSpacing.s16),
          child: Row(
            children: [
              SkeletonBox(width: 40, height: 40),
              SizedBox(width: AppSpacing.s16),
              Expanded(child: SkeletonBox(height: 14)),
              SizedBox(width: AppSpacing.s32),
              SkeletonBox(width: 44, height: 24, radius: AppRadius.fullAll),
            ],
          ),
        );
    return ListView(
      physics: const NeverScrollableScrollPhysics(),
      padding: const EdgeInsets.all(AppSpacing.s16),
      children: [
        const SkeletonBox(width: 80, height: 10),
        const SizedBox(height: AppSpacing.s8),
        AppCard(padding: null, child: Column(children: [row(), row()])),
        const SizedBox(height: AppSpacing.s24),
        const SkeletonBox(width: 120, height: 10),
        const SizedBox(height: AppSpacing.s8),
        AppCard(
            padding: null,
            child: Column(children: [row(), row(), row(), row()])),
      ],
    );
  }
}
