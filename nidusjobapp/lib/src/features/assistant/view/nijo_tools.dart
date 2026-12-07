import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:nidusjob_mobile/src/const/app_colors.dart';
import 'package:nidusjob_mobile/src/const/app_text.dart';
import 'package:nidusjob_mobile/src/const/app_tokens.dart';
import 'package:nidusjob_mobile/src/features/assistant/model/nijo_extras_models.dart';
import 'package:nidusjob_mobile/src/features/assistant/provider/autopilot_provider.dart';
import 'package:nidusjob_mobile/src/features/assistant/provider/nijo_extras_provider.dart';
import 'package:nidusjob_mobile/src/features/assistant/view/assistant_activity_view.dart';
import 'package:nidusjob_mobile/src/features/assistant/view/autopilot_view.dart';
import 'package:nidusjob_mobile/src/features/assistant/view/autopilot_widgets.dart';
import 'package:nidusjob_mobile/src/features/assistant/view/mock_interview_view.dart';
import 'package:nidusjob_mobile/src/features/assistant/view/nijo_guide.dart';
import 'package:nidusjob_mobile/src/utils/snack_utils.dart';
import 'package:nidusjob_mobile/src/widgets/app_blocks.dart';
import 'package:nidusjob_mobile/src/widgets/app_states.dart';

// Nijo's menu (⋮) and its sheets: what Nijo remembers, the daily brief,
// and the 👎 "what went wrong?" sheet. Web: MemoryPanel, DailyBriefCard's
// settings, AnswerFeedback.

/// Scrollable bottom-sheet shell with a title (and optional trailing).
class _Sheet extends StatelessWidget {
  final String title;
  final Widget? trailing;
  final Widget child;
  const _Sheet({required this.title, this.trailing, required this.child});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
      child: ConstrainedBox(
        constraints:
            BoxConstraints(maxHeight: MediaQuery.sizeOf(context).height * 0.85),
        child: AppSheet(
          padding: const EdgeInsets.fromLTRB(
              AppSpacing.s16, AppSpacing.s12, AppSpacing.s16, AppSpacing.s16),
          child: Flexible(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    Expanded(child: Text(title, style: AppText.title)),
                    ?trailing,
                  ],
                ),
                const SizedBox(height: AppSpacing.s8),
                Flexible(child: SingleChildScrollView(child: child)),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

Future<void> _open(BuildContext context, Widget sheet) => showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => sheet,
    );

// ── Menu ───────────────────────────────────────────────────────────────────

/// ⋮ in Nijo's header: Autopilot (when the plan has it), memory, daily
/// brief, mock interview, activity and "How to use Nijo". A green dot
/// while autopilot is on.
class NijoMenuButton extends ConsumerWidget {
  final bool autopilot;

  /// The guide's "Try it": puts an example in the chat box.
  final ValueChanged<String>? onTry;
  const NijoMenuButton({super.key, required this.autopilot, this.onTry});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final on = autopilot && (ref.watch(autoApplyProvider).value?.enabled ?? false);
    // Web: an amber count of actions waiting for the user's OK, or a dot
    // for activity they haven't seen yet.
    final summary = ref.watch(activitySummaryProvider).value;
    final seen = ref.watch(activitySeenProvider);
    final waiting = summary?.counts?.pending ?? 0;
    final fresh = waiting == 0 && seen > 0 && (summary?.latestId ?? 0) > seen;
    PopupMenuItem<String> item(String value, IconData icon, String label,
            [Widget? trailing]) =>
        PopupMenuItem(
          value: value,
          child: Row(
            children: [
              Icon(icon, size: 20, color: AppColors.brand950),
              const SizedBox(width: AppSpacing.s12),
              Expanded(child: Text(label, style: AppText.body)),
              ?trailing,
            ],
          ),
        );

    return PopupMenuButton<String>(
      tooltip: waiting > 0
          ? 'More — $waiting waiting for your OK'
          : fresh
              ? 'More — new activity'
              : 'More',
      icon: Stack(
        clipBehavior: Clip.none,
        children: [
          const Icon(Icons.more_vert_rounded, color: AppColors.title),
          if (waiting > 0)
            Positioned(
              right: -6,
              top: -6,
              child: _WaitingBadge(count: waiting),
            )
          else if (on || fresh)
            Positioned(
              right: -1,
              top: -1,
              child: Container(
                width: 9,
                height: 9,
                decoration: BoxDecoration(
                  color: AppColors.success,
                  shape: BoxShape.circle,
                  border: Border.all(color: AppColors.surface, width: 1.5),
                ),
              ),
            ),
        ],
      ),
      onSelected: (v) => switch (v) {
        'autopilot' => context.push(AutopilotView.routePath),
        'memory' => showMemorySheet(context),
        'brief' => showBriefSheet(context),
        'mock' => context.push(MockInterviewView.routePath),
        'activity' => context.push(AssistantActivityView.routePath),
        'guide' => showNijoGuide(context, onTry: onTry),
        _ => null,
      },
      itemBuilder: (_) => [
        if (autopilot)
          item('autopilot', Icons.rocket_launch_outlined, 'Autopilot',
              AppStatusChip(
                  label: on ? 'On' : 'Off',
                  tone: on ? AppTone.success : AppTone.neutral)),
        item('memory', Icons.bookmarks_outlined, 'What Nijo remembers'),
        item('brief', Icons.wb_sunny_outlined, 'Daily brief'),
        item('mock', Icons.record_voice_over_outlined, 'Mock interview'),
        item(
          'activity',
          Icons.list_alt_rounded,
          "Nijo's activity",
          waiting > 0
              ? AppStatusChip(label: '$waiting waiting', tone: AppTone.warning)
              : fresh
                  ? const AppStatusChip(label: 'New', tone: AppTone.success)
                  : null,
        ),
        item('guide', Icons.help_outline_rounded, 'How to use Nijo'),
      ],
    );
  }
}

/// Amber count (9+) on Nijo's ⋮: actions waiting for the user's OK.
class _WaitingBadge extends StatelessWidget {
  final int count;
  const _WaitingBadge({required this.count});

  @override
  Widget build(BuildContext context) {
    return Container(
      constraints: const BoxConstraints(minWidth: 18),
      height: 18,
      padding: const EdgeInsets.symmetric(horizontal: 5),
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: AppColors.warningText,
        borderRadius: AppRadius.fullAll,
        border: Border.all(color: AppColors.surface, width: 1.5),
      ),
      child: Text(
        count > 9 ? '9+' : '$count',
        style: AppText.micro.copyWith(
            color: AppColors.surface, fontWeight: FontWeight.w700, height: 1),
      ),
    );
  }
}

// ── What Nijo remembers ────────────────────────────────────────────────────

Future<void> showMemorySheet(BuildContext context) =>
    _open(context, const _MemorySheet());

class _MemorySheet extends ConsumerStatefulWidget {
  const _MemorySheet();

  @override
  ConsumerState<_MemorySheet> createState() => _MemorySheetState();
}

class _MemorySheetState extends ConsumerState<_MemorySheet> {
  static const _examples = ['Only remote jobs', 'Minimum salary BDT 60,000', 'Never apply to '];
  final _draft = TextEditingController();
  final _focus = FocusNode();
  bool _saving = false;
  int? _deleting;

  @override
  void dispose() {
    _draft.dispose();
    _focus.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final text = _draft.text.trim();
    if (text.isEmpty || _saving) return;
    setState(() => _saving = true);
    final error = await ref.read(memoriesProvider.notifier).add(text);
    if (!mounted) return;
    setState(() => _saving = false);
    if (error != null) {
      context.showErrorSnackBar(error);
    } else {
      _draft.clear();
    }
  }

  Future<void> _remove(int id) async {
    setState(() => _deleting = id);
    final error = await ref.read(memoriesProvider.notifier).remove(id);
    if (!mounted) return;
    setState(() => _deleting = null);
    if (error != null) context.showErrorSnackBar(error);
  }

  Future<void> _forgetAll() async {
    final ok = await confirmDestructive(
      context,
      title: 'Forget everything?',
      message: 'Nijo forgets all your preferences and companies to avoid.',
      action: 'Forget all',
    );
    if (!ok || !mounted) return;
    final error = await ref.read(memoriesProvider.notifier).forgetAll();
    if (error != null && mounted) context.showErrorSnackBar(error);
  }

  @override
  Widget build(BuildContext context) {
    final mem = ref.watch(memoriesProvider);
    final data = mem.value;
    return _Sheet(
      title: 'What Nijo remembers',
      trailing: data == null
          ? null
          : Text('${data.items.length} / ${data.max}',
              style: AppText.caption.copyWith(color: AppColors.muted)),
      child: switch (mem) {
        AsyncValue(:final value?) => _body(value),
        AsyncValue(:final error?) when !mem.isLoading => AppErrorState(
            message: '$error',
            onRetry: () => ref.invalidate(memoriesProvider),
          ),
        _ => const Padding(
            padding: EdgeInsets.all(AppSpacing.s32),
            child: Center(child: CircularProgressIndicator()),
          ),
      },
    );
  }

  Widget _body(NijoMemories m) {
    final prefs = m.items.where((x) => !x.avoidCompany).toList();
    final avoid = m.items.where((x) => x.avoidCompany).toList();
    final full = m.items.length >= m.max;

    Widget group(String title, IconData icon, List<NijoMemory> items) => Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const SizedBox(height: AppSpacing.s12),
            Row(
              children: [
                Icon(icon, size: 14, color: AppColors.muted),
                const SizedBox(width: AppSpacing.s4),
                Text('${title.toUpperCase()} · ${items.length}',
                    style: AppText.micro.copyWith(
                        color: AppColors.muted,
                        fontWeight: FontWeight.w600,
                        letterSpacing: 0.4)),
              ],
            ),
            for (final x in items)
              Padding(
                padding: const EdgeInsets.only(top: AppSpacing.s4),
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(x.text,
                              style: AppText.label.copyWith(color: AppColors.title)),
                          Text(
                            [
                              x.source == 'page' ? 'Added by you' : 'Saved from chat',
                              if (x.createdAt != null) dayGroupLabel(x.createdAt!),
                            ].join(' · '),
                            style: AppText.caption.copyWith(color: AppColors.muted),
                          ),
                        ],
                      ),
                    ),
                    IconButton(
                      tooltip: 'Forget this',
                      onPressed: _deleting == null ? () => _remove(x.id) : null,
                      icon: _deleting == x.id
                          ? const SizedBox(
                              width: 16,
                              height: 16,
                              child: CircularProgressIndicator(strokeWidth: 2))
                          : const Icon(Icons.close_rounded,
                              size: 18, color: AppColors.muted),
                    ),
                  ],
                ),
              ),
          ],
        );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          'Nijo uses these when it finds and applies to jobs for you. Tell it '
          'in chat ("remember I only want remote jobs") or add them here.',
          style: AppText.label.copyWith(color: AppColors.body),
        ),
        if (!m.available)
          autopilotNotice('Memory is switched off right now. You can still '
              'see and delete what Nijo remembers.'),
        if (m.items.isEmpty)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: AppSpacing.s16),
            child: Text('Nothing yet.',
                textAlign: TextAlign.center,
                style: AppText.label.copyWith(color: AppColors.muted)),
          ),
        if (prefs.isNotEmpty)
          group('Your preferences', Icons.auto_awesome_outlined, prefs),
        if (avoid.isNotEmpty)
          group('Companies to avoid', Icons.block_rounded, avoid),
        if (m.available) ...[
          const SizedBox(height: AppSpacing.s16),
          TextField(
            controller: _draft,
            focusNode: _focus,
            enabled: !full && !_saving,
            textCapitalization: TextCapitalization.sentences,
            textInputAction: TextInputAction.done,
            onSubmitted: (_) => _save(),
            decoration: InputDecoration(
              hintText: full ? 'Memory is full (${m.max})' : 'e.g. I prefer jobs in Dhaka',
              suffixIcon: IconButton(
                tooltip: 'Remember this',
                onPressed: full || _saving ? null : _save,
                icon: _saving
                    ? const SizedBox(
                        width: 16,
                        height: 16,
                        child: CircularProgressIndicator(strokeWidth: 2))
                    : const Icon(Icons.add_rounded),
              ),
            ),
          ),
          const SizedBox(height: AppSpacing.s8),
          Wrap(
            spacing: AppSpacing.s8,
            runSpacing: AppSpacing.s8,
            children: [
              for (final e in _examples)
                if (!m.items.any((x) => x.text.toLowerCase() == e.trim().toLowerCase()))
                FilterPill(
                  label: e.trim().endsWith('to') ? 'Never apply to…' : e,
                  icon: Icons.add_rounded,
                  selected: false,
                  onTap: () {
                    _draft.text = e;
                    _draft.selection =
                        TextSelection.collapsed(offset: _draft.text.length);
                    _focus.requestFocus();
                  },
                ),
            ],
          ),
        ],
        if (m.items.isNotEmpty) ...[
          const SizedBox(height: AppSpacing.s16),
          TextButton(
            onPressed: _forgetAll,
            style: TextButton.styleFrom(foregroundColor: AppColors.errorText),
            child: const Text('Forget everything'),
          ),
        ],
      ],
    );
  }
}

// ── Daily brief ────────────────────────────────────────────────────────────

Future<void> showBriefSheet(BuildContext context) =>
    _open(context, const _BriefSheet());

class _BriefSheet extends ConsumerStatefulWidget {
  const _BriefSheet();

  @override
  ConsumerState<_BriefSheet> createState() => _BriefSheetState();
}

class _BriefSheetState extends ConsumerState<_BriefSheet> {
  bool _busy = false;

  Future<void> _change({bool? enabled, int? hour}) async {
    setState(() => _busy = true);
    final error = await ref
        .read(briefProvider.notifier)
        .change(enabled: enabled, hour: hour);
    if (!mounted) return;
    setState(() => _busy = false);
    if (error != null) context.showErrorSnackBar(error);
  }

  @override
  Widget build(BuildContext context) {
    final brief = ref.watch(briefProvider);
    return _Sheet(
      title: 'Daily brief',
      child: switch (brief) {
        AsyncValue(:final value?) => Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                'Each morning Nijo sums up what changed: new matching jobs, '
                'replies, interviews and anything waiting for you.',
                style: AppText.label.copyWith(color: AppColors.body),
              ),
              const SizedBox(height: AppSpacing.s12),
              if (!value.available || value.hour == null)
                autopilotNotice("The daily brief isn't available right now.",
                    tone: AppTone.neutral, icon: Icons.info_outline_rounded)
              else ...[
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  value: value.enabled,
                  onChanged: _busy ? null : (v) => _change(enabled: v),
                  title: Text('Send me the daily brief', style: AppText.body),
                  subtitle: Text(
                    value.enabled
                        ? 'Every day at ${hourLabel(value.hour!)}.'
                        : 'The daily brief is off.',
                    style: AppText.caption.copyWith(color: AppColors.muted),
                  ),
                ),
                if (value.enabled) ...[
                  const SizedBox(height: AppSpacing.s8),
                  DropdownButtonFormField<int>(
                    initialValue: value.hour,
                    decoration: const InputDecoration(labelText: 'Time'),
                    items: [
                      for (var h = 0; h < 24; h++)
                        DropdownMenuItem(value: h, child: Text(hourLabel(h))),
                    ],
                    onChanged: _busy
                        ? null
                        : (h) {
                            if (h != null && h != value.hour) _change(hour: h);
                          },
                  ),
                ],
              ],
            ],
          ),
        AsyncValue(:final error?) when !brief.isLoading => AppErrorState(
            message: '$error',
            onRetry: () => ref.invalidate(briefProvider),
          ),
        _ => const Padding(
            padding: EdgeInsets.all(AppSpacing.s32),
            child: Center(child: CircularProgressIndicator()),
          ),
      },
    );
  }
}

// ── 👎: what went wrong? ───────────────────────────────────────────────────

/// Asks why (one tap) and an optional note; returns (reason, note) or null.
Future<({String reason, String note})?> showFeedbackSheet(BuildContext context) {
  String reason = '';
  final note = TextEditingController();
  return showModalBottomSheet<({String reason, String note})>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (ctx) => StatefulBuilder(
      builder: (ctx, set) => _Sheet(
        title: 'What went wrong?',
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text('Optional — it helps NidusJob make Nijo better.',
                style: AppText.label.copyWith(color: AppColors.body)),
            const SizedBox(height: AppSpacing.s12),
            Wrap(
              spacing: AppSpacing.s8,
              runSpacing: AppSpacing.s8,
              children: [
                for (final (key, label) in feedbackReasons)
                  FilterPill(
                    label: label,
                    selected: reason == key,
                    onTap: () => set(() => reason = reason == key ? '' : key),
                  ),
              ],
            ),
            const SizedBox(height: AppSpacing.s12),
            TextField(
              controller: note,
              maxLines: 3,
              maxLength: 500,
              textCapitalization: TextCapitalization.sentences,
              decoration: const InputDecoration(
                hintText: 'Tell NidusJob more (the team reads this note, not your chat)',
              ),
            ),
            const SizedBox(height: AppSpacing.s8),
            FilledButton(
              onPressed: () =>
                  Navigator.pop(ctx, (reason: reason, note: note.text)),
              child: const Text('Send'),
            ),
            const SizedBox(height: AppSpacing.s8),
            OutlinedButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('Skip'),
            ),
          ],
        ),
      ),
    ),
  );
}
