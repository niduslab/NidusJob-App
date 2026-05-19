import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:nidusjob_mobile/src/const/app_colors.dart';
import 'package:nidusjob_mobile/src/features/notifications/model/notification_preferences_model.dart';
import 'package:nidusjob_mobile/src/features/notifications/provider/notification_preferences_provider.dart';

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
    if (err != null && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(err),
          backgroundColor: AppColors.error,
          behavior: SnackBarBehavior.floating,
        ),
      );
    }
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

    return Scaffold(
      backgroundColor: const Color(0xFFF8F9FA),
      appBar: AppBar(
        backgroundColor: AppColors.primaryDark,
        foregroundColor: Colors.white,
        elevation: 0,
        centerTitle: false,
        title: const Text(
          'Notification Settings',
          style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18),
        ),
      ),
      body: asyncPrefs.when(
        loading: () => const Center(
          child: CircularProgressIndicator(color: AppColors.primary),
        ),
        error: (err, _) => Center(
          child: Padding(
            padding: const EdgeInsets.all(32),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(Icons.wifi_off_rounded,
                    size: 48, color: Colors.grey.shade400),
                const SizedBox(height: 16),
                Text(
                  err.toString(),
                  textAlign: TextAlign.center,
                  style: const TextStyle(fontSize: 14, color: Colors.black54),
                ),
                const SizedBox(height: 16),
                TextButton(
                  onPressed: () => ref
                      .read(notificationPreferencesProvider.notifier)
                      .refresh(),
                  child: const Text('Retry'),
                ),
              ],
            ),
          ),
        ),
        data: (prefs) {
          if (prefs == null) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(32),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(Icons.notifications_off_outlined,
                        size: 48, color: Colors.grey.shade400),
                    const SizedBox(height: 16),
                    const Text(
                      'Could not load notification preferences.',
                      textAlign: TextAlign.center,
                      style: TextStyle(fontSize: 14, color: Colors.black54),
                    ),
                    const SizedBox(height: 16),
                    TextButton(
                      onPressed: () => ref
                          .read(notificationPreferencesProvider.notifier)
                          .refresh(),
                      child: const Text('Retry'),
                    ),
                  ],
                ),
              ),
            );
          }
          return _buildContent(prefs);
        },
      ),
    );
  }

  Widget _buildContent(NotificationPreferencesModel prefs) {
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 40),
      children: [
        // ── Global ────────────────────────────────────────────────────────
        _SectionLabel('Global'),
        _Card(children: [
          _ToggleTile(
            icon: Icons.email_outlined,
            label: 'Email Notifications',
            subtitle: 'Receive updates via email',
            value: prefs.receiveEmailNotifications,
            onChanged: (v) =>
                _save(prefs.copyWith(receiveEmailNotifications: v)),
          ),
          const Divider(height: 1, indent: 56),
          _ToggleTile(
            icon: Icons.notifications_outlined,
            label: 'Push Notifications',
            subtitle: 'Receive in-app push alerts',
            value: prefs.receivePushNotifications,
            onChanged: (v) =>
                _save(prefs.copyWith(receivePushNotifications: v)),
          ),
        ]),
        const SizedBox(height: 20),

        // ── Notification Types ─────────────────────────────────────────────
        _SectionLabel('Notification Types'),
        _Card(
          children: _notificationTypes
              .asMap()
              .entries
              .map((entry) {
                final i = entry.key;
                final t = entry.value;
                return Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (i != 0) const Divider(height: 1, indent: 56),
                    _ToggleTile(
                      icon: t.icon,
                      label: t.label,
                      value: prefs.isTypeEnabled(t.type),
                      onChanged: (_) => _save(prefs.toggleType(t.type)),
                    ),
                  ],
                );
              })
              .toList(),
        ),
        const SizedBox(height: 20),

        // ── Quiet Hours ──────────────────────────────────────────────────
        _SectionLabel('Quiet Hours'),
        _Card(children: [
          _ToggleTile(
            icon: Icons.bedtime_outlined,
            label: 'Enable Quiet Hours',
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
            const Divider(height: 1, indent: 56),
            _TimeTile(
              icon: Icons.nights_stay_outlined,
              label: 'Start Time',
              time: prefs.quietHoursStart,
              onTap: () => _pickTime(prefs: prefs, isStart: true),
            ),
            const Divider(height: 1, indent: 56),
            _TimeTile(
              icon: Icons.wb_sunny_outlined,
              label: 'End Time',
              time: prefs.quietHoursEnd,
              onTap: () => _pickTime(prefs: prefs, isStart: false),
            ),
          ],
        ]),
      ],
    );
  }
}

// ── Notification type definitions ─────────────────────────────────────────────

class _NotifType {
  final String type;
  final String label;
  final IconData icon;
  const _NotifType(this.type, this.label, this.icon);
}

const _notificationTypes = [
  _NotifType('application_status_update', 'Application Updates',
      Icons.assignment_turned_in_outlined),
  _NotifType(
      'application_accepted', 'Application Accepted', Icons.check_circle_outline),
  _NotifType('application_rejected', 'Application Rejected',
      Icons.cancel_outlined),
  _NotifType('interview_scheduled_notification', 'Interview Scheduled',
      Icons.event_outlined),
  _NotifType('new_applicant', 'New Applicant', Icons.person_add_outlined),
  _NotifType('job_deadline_reminder', 'Deadline Reminders',
      Icons.access_time_outlined),
  _NotifType('job_closed', 'Job Closed', Icons.work_off_outlined),
  _NotifType('recommended_job', 'Job Recommendations',
      Icons.recommend_outlined),
  _NotifType('profile_viewed', 'Profile Views', Icons.visibility_outlined),
  _NotifType(
      'discount_coupon', 'Offers & Discounts', Icons.local_offer_outlined),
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

class _SectionLabel extends StatelessWidget {
  final String text;
  const _SectionLabel(this.text);

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(left: 4, bottom: 8),
      child: Text(
        text.toUpperCase(),
        style: TextStyle(
          fontSize: 11,
          fontWeight: FontWeight.w700,
          color: AppColors.grey500,
          letterSpacing: 0.8,
        ),
      ),
    );
  }
}

class _Card extends StatelessWidget {
  final List<Widget> children;
  const _Card({required this.children});

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.03),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: children,
      ),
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
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 2),
      leading: Container(
        width: 36,
        height: 36,
        decoration: BoxDecoration(
          color: AppColors.primary.withValues(alpha: 0.1),
          borderRadius: BorderRadius.circular(8),
        ),
        child: Icon(icon, size: 18, color: AppColors.primary),
      ),
      title: Text(
        label,
        style: const TextStyle(
          fontSize: 14,
          fontWeight: FontWeight.w500,
          color: AppColors.black87,
        ),
      ),
      subtitle: subtitle != null
          ? Text(subtitle!,
              style: TextStyle(fontSize: 12, color: AppColors.grey500))
          : null,
      trailing: Switch(
        value: value,
        onChanged: onChanged,
        activeThumbColor: Colors.white,
        activeTrackColor: AppColors.primary,
      ),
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
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 2),
      onTap: onTap,
      leading: Container(
        width: 36,
        height: 36,
        decoration: BoxDecoration(
          color: AppColors.primary.withValues(alpha: 0.1),
          borderRadius: BorderRadius.circular(8),
        ),
        child: Icon(icon, size: 18, color: AppColors.primary),
      ),
      title: Text(
        label,
        style: const TextStyle(
          fontSize: 14,
          fontWeight: FontWeight.w500,
          color: AppColors.black87,
        ),
      ),
      trailing: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            _formatTimeStr(time),
            style: TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w600,
              color: AppColors.primary,
            ),
          ),
          const SizedBox(width: 4),
          Icon(Icons.chevron_right_rounded,
              size: 20, color: AppColors.grey400),
        ],
      ),
    );
  }
}
