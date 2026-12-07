import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:nidusjob_mobile/src/const/app_colors.dart';
import 'package:nidusjob_mobile/src/const/app_text.dart';
import 'package:nidusjob_mobile/src/const/app_tokens.dart';
import 'package:nidusjob_mobile/src/features/assistant/model/assistant_format.dart';
import 'package:nidusjob_mobile/src/features/assistant/model/assistant_models.dart';
import 'package:nidusjob_mobile/src/features/assistant/model/autopilot_models.dart';
import 'package:nidusjob_mobile/src/features/assistant/provider/autopilot_provider.dart';
import 'package:nidusjob_mobile/src/features/assistant/view/assistant_view.dart';
import 'package:nidusjob_mobile/src/utils/snack_utils.dart';
import 'package:nidusjob_mobile/src/widgets/app_blocks.dart';

// Autopilot at a glance + its three editors (web: AutopilotSummary,
// MinMatchEditor, FocusEditor, PaceEditor). The editors are bottom sheets
// that save through a callback, so the live rule and the "turn on?" card
// share them.

/// Turning autopilot on happens in chat (Nijo asks what to focus on).
const autopilotTurnOnAsk = 'Keep applying to new jobs that match me';

String _day(DateTime d) {
  const m = ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep',
    'Oct', 'Nov', 'Dec'];
  return '${d.day} ${m[d.month - 1]}';
}

String _time(DateTime d) {
  final h = d.hour % 12 == 0 ? 12 : d.hour % 12;
  return '$h:${d.minute.toString().padLeft(2, '0')} ${d.hour < 12 ? 'AM' : 'PM'}';
}

/// "Today, 3:20 PM" / "12 Nov, 9:05 AM".
String whenLabel(DateTime d) {
  final now = DateTime.now();
  final today = DateTime(now.year, now.month, now.day);
  final day = DateTime(d.year, d.month, d.day);
  if (day == today) return 'Today, ${_time(d)}';
  if (today.difference(day).inDays == 1) return 'Yesterday, ${_time(d)}';
  return '${_day(d)}, ${_time(d)}';
}

/// Small "Change" link used in the summary and the "turn on?" card.
class AutopilotEditLink extends StatelessWidget {
  final String label;
  final VoidCallback? onTap;
  const AutopilotEditLink(this.label, {super.key, this.onTap});

  @override
  Widget build(BuildContext context) => TextButton.icon(
        onPressed: onTap,
        icon: const Icon(Icons.edit_outlined, size: 14),
        label: Text(label),
        style: TextButton.styleFrom(
          foregroundColor: AppColors.brand700,
          minimumSize: const Size(0, 36),
          padding: const EdgeInsets.symmetric(horizontal: AppSpacing.s8),
          textStyle: AppText.caption.copyWith(fontWeight: FontWeight.w600),
          visualDensity: VisualDensity.compact,
        ),
      );
}

/// A number tile (min match, today, plan).
class _Tile extends StatelessWidget {
  final Widget value;
  final String label;
  final Widget? footer;
  const _Tile({required this.value, required this.label, this.footer});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(
          AppSpacing.s8, AppSpacing.s12, AppSpacing.s8, AppSpacing.s8),
      decoration: const BoxDecoration(
        color: AppColors.sunken,
        borderRadius: AppRadius.mdAll,
      ),
      child: Column(
        children: [
          value,
          const SizedBox(height: AppSpacing.s4),
          Text(label.toUpperCase(),
              textAlign: TextAlign.center,
              style: AppText.micro.copyWith(
                  color: AppColors.muted,
                  fontWeight: FontWeight.w600,
                  letterSpacing: 0.4)),
          ?footer,
        ],
      ),
    );
  }
}

/// One part of the rule (which jobs, which CV).
class _Section extends StatelessWidget {
  final IconData icon;
  final String title;
  final Widget? action;
  final Widget child;
  const _Section(
      {required this.icon, required this.title, this.action, required this.child});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: AppSpacing.s16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, size: 16, color: AppColors.brand700),
              const SizedBox(width: AppSpacing.s8),
              Expanded(
                child: Text(title,
                    style: AppText.label.copyWith(
                        color: AppColors.title, fontWeight: FontWeight.w600)),
              ),
              ?action,
            ],
          ),
          const SizedBox(height: AppSpacing.s4),
          child,
        ],
      ),
    );
  }
}

Widget autopilotNotice(String text, {AppTone tone = AppTone.warning, IconData? icon}) =>
    Container(
      margin: const EdgeInsets.only(top: AppSpacing.s12),
      padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.s12, vertical: AppSpacing.s8),
      decoration: BoxDecoration(color: tone.soft, borderRadius: AppRadius.mdAll),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon ?? Icons.warning_amber_rounded, size: 16, color: tone.text),
          const SizedBox(width: AppSpacing.s8),
          Expanded(
            child: Text(text, style: AppText.caption.copyWith(color: tone.text)),
          ),
        ],
      ),
    );

/// Focus chips ("AI engineer", "Marketing"…), first [preview] then "+N more".
class AutopilotFocusChips extends StatefulWidget {
  final List<String> focus;
  const AutopilotFocusChips(this.focus, {super.key});

  @override
  State<AutopilotFocusChips> createState() => _AutopilotFocusChipsState();
}

class _AutopilotFocusChipsState extends State<AutopilotFocusChips> {
  static const _preview = 6;
  bool _all = false;

  @override
  Widget build(BuildContext context) {
    final f = widget.focus;
    final shown = _all ? f : f.take(_preview).toList();
    return Wrap(
      spacing: AppSpacing.s4,
      runSpacing: AppSpacing.s4,
      children: [
        for (final t in shown) AppStatusChip(label: t, tone: AppTone.brand),
        if (f.length > _preview)
          InkWell(
            onTap: () => setState(() => _all = !_all),
            borderRadius: AppRadius.smAll,
            child: AppStatusChip(
                label: _all ? 'Show less' : '+${f.length - _preview} more'),
          ),
      ],
    );
  }
}

/// The CV(s) autopilot sends, with the cover-letter choice.
List<({String who, String cv})> autopilotCvRows(AutoApplyData s) {
  if (s.cvRoutes.isNotEmpty) {
    return [
      for (final r in s.cvRoutes) (who: 'For ${r.titles.join(', ')}', cv: r.cv),
      if (s.cv != null) (who: 'Any other job', cv: s.cv!),
    ];
  }
  if (s.cv == null) return const [];
  return [
    (
      who: s.cvFollowsPrimary ? 'Your primary CV' : 'Every job',
      cv: s.cv!,
    ),
  ];
}

Widget autopilotCvList(AutoApplyData s) {
  final rows = autopilotCvRows(s);
  if (rows.isEmpty) {
    return Text('No CV uploaded yet — nothing can be sent until you add one.',
        style: AppText.caption.copyWith(color: AppColors.warningText));
  }
  return Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      for (final r in rows)
        Container(
          margin: const EdgeInsets.only(top: AppSpacing.s4),
          padding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.s12, vertical: AppSpacing.s8),
          decoration: BoxDecoration(
            color: AppColors.surface,
            borderRadius: AppRadius.smAll,
            border: Border.all(color: AppColors.border),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(r.who,
                  style: AppText.caption.copyWith(color: AppColors.muted),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis),
              Row(
                children: [
                  const Icon(Icons.description_outlined,
                      size: 14, color: AppColors.brand700),
                  const SizedBox(width: AppSpacing.s4),
                  Expanded(
                    child: Text(r.cv,
                        style: AppText.label.copyWith(
                            color: AppColors.brand700,
                            fontWeight: FontWeight.w600),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis),
                  ),
                ],
              ),
            ],
          ),
        ),
    ],
  );
}

/// Autopilot at a glance. [live] = the real rule (editable, with Pause /
/// Stop / Turn on); otherwise a chat snapshot.
class AutopilotSummary extends ConsumerStatefulWidget {
  final AutoApplyData state;
  final bool live;

  /// Under the snapshot when the rule changed since.
  final String? note;

  const AutopilotSummary({
    super.key,
    required this.state,
    this.live = false,
    this.note,
  });

  @override
  ConsumerState<AutopilotSummary> createState() => _AutopilotSummaryState();
}

class _AutopilotSummaryState extends ConsumerState<AutopilotSummary> {
  bool _pausing = false;
  bool _stopping = false;

  AutoApplyNotifier get _rule => ref.read(autoApplyProvider.notifier);

  Future<void> _run(Future<String?> Function() call,
      void Function(bool) busy) async {
    setState(() => busy(true));
    final error = await call();
    if (!mounted) return;
    setState(() => busy(false));
    if (error != null) context.showErrorSnackBar(error);
  }

  Future<void> _confirmStop() async {
    final ok = await confirmDestructive(
      context,
      title: 'Stop autopilot?',
      message: "I'll stop applying for you. Applications already sent stay "
          'sent. You can turn it on again any time in chat.',
      action: 'Stop',
    );
    if (ok) await _run(_rule.stop, (v) => _stopping = v);
  }

  @override
  Widget build(BuildContext context) {
    final s = widget.state;
    final live = widget.live;
    final limit = s.dailyLimit ?? 0;
    final hasPace = s.maxDailyLimit != null;
    final focus = s.focus;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // Status
        Row(
          children: [
            AppIconTile(Icons.rocket_launch_outlined,
                color: s.enabled ? AppTone.success.text : AppColors.muted,
                background: s.enabled ? AppTone.success.soft : AppColors.sunken),
            const SizedBox(width: AppSpacing.s12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      const Flexible(
                          child: Text('Autopilot',
                              style: AppText.subtitle,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis)),
                      const SizedBox(width: AppSpacing.s8),
                      AppStatusChip(
                        label: s.enabled ? 'On' : 'Off',
                        tone: s.enabled ? AppTone.success : AppTone.neutral,
                      ),
                    ],
                  ),
                  Text(
                    s.enabled
                        ? 'Applying to new jobs that match you, all by itself.'
                        : "Turn it on and I'll keep applying to new jobs that match you.",
                    style: AppText.caption.copyWith(color: AppColors.body),
                  ),
                ],
              ),
            ),
          ],
        ),
        const SizedBox(height: AppSpacing.s12),
        // The numbers
        IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Expanded(
                child: _Tile(
                  value: SizedBox(
                    width: 44,
                    height: 44,
                    child: Stack(
                      alignment: Alignment.center,
                      children: [
                        Positioned.fill(
                          child: CircularProgressIndicator(
                            value: s.minMatch / 100,
                            strokeWidth: 4,
                            backgroundColor: AppColors.border,
                            color: AppColors.brand600,
                          ),
                        ),
                        Text('${s.minMatch}%',
                            style: AppText.caption.copyWith(
                                color: AppColors.brand700,
                                fontWeight: FontWeight.w700)),
                      ],
                    ),
                  ),
                  label: 'Min match',
                  footer: live
                      ? AutopilotEditLink('Change',
                          onTap: () => showMinMatchSheet(context,
                              current: s.minMatch, onSave: _rule.setMinMatch))
                      : null,
                ),
              ),
              const SizedBox(width: AppSpacing.s8),
              Expanded(
                child: _Tile(
                  value: Text.rich(
                    TextSpan(children: [
                      TextSpan(text: '${s.appliedToday}'),
                      if (limit > 0)
                        TextSpan(
                          text: ' / $limit',
                          style: AppText.label.copyWith(color: AppColors.muted),
                        ),
                    ]),
                    style: AppText.headline,
                  ),
                  label: 'Applied today',
                  footer: Column(
                    children: [
                      const SizedBox(height: AppSpacing.s4),
                      if (limit > 0)
                        ClipRRect(
                          borderRadius: AppRadius.fullAll,
                          child: LinearProgressIndicator(
                            value: (s.appliedToday / limit).clamp(0.0, 1.0),
                            minHeight: 4,
                            backgroundColor: AppColors.border,
                            color: AppColors.brand600,
                          ),
                        )
                      else
                        Text('No daily limit',
                            style: AppText.micro.copyWith(color: AppColors.muted)),
                      if (live && hasPace)
                        AutopilotEditLink('Pace',
                            onTap: () => showPaceSheet(
                                  context,
                                  ownDailyLimit: s.ownDailyLimit,
                                  maxDailyLimit: s.maxDailyLimit ?? 0,
                                  activeUntil: s.activeUntil,
                                  onSave: (d, r) =>
                                      _rule.setPace(dailyLimit: d, runForDays: r),
                                )),
                    ],
                  ),
                ),
              ),
              if (hasPace) ...[
                const SizedBox(width: AppSpacing.s8),
                Expanded(
                  child: _Tile(
                    value: Text(
                      s.planApplicationsLeft == null
                          ? '∞'
                          : '${s.planApplicationsLeft}',
                      style: AppText.headline,
                    ),
                    label: 'Left on plan',
                    footer: Padding(
                      padding: const EdgeInsets.only(top: AppSpacing.s4),
                      child: Text(
                        s.activeUntil != null
                            ? 'Runs until ${_day(s.activeUntil!)}'
                            : 'Runs until you stop it',
                        textAlign: TextAlign.center,
                        style: AppText.micro.copyWith(color: AppColors.muted),
                      ),
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),
        // Which jobs
        if (s.hasFocus)
          _Section(
            icon: Icons.track_changes_rounded,
            title: focus.isEmpty
                ? 'Applies to any job that matches'
                : 'Applies to ${focus.length} kind${focus.length == 1 ? '' : 's'} of job',
            action: live
                ? AutopilotEditLink(focus.isEmpty ? 'Pick jobs' : 'Change',
                    onTap: () => showFocusSheet(
                          context,
                          titles: s.titles,
                          categories: [for (final c in s.categories) c.slug],
                          onSave: _rule.setFocus,
                        ))
                : null,
            child: focus.isEmpty
                ? Text('Every new job at or above your minimum match.',
                    style: AppText.caption.copyWith(color: AppColors.body))
                : AutopilotFocusChips(focus),
          ),
        // Which CV
        if (s.hasCv)
          _Section(
            icon: Icons.description_outlined,
            title: s.cvRoutes.isNotEmpty ? 'CV for each kind of job' : 'CV it sends',
            action: s.cv == null
                ? null
                : AppStatusChip(
                    label: s.withCoverLetter ? 'AI cover letter' : 'No cover letter',
                    tone: s.withCoverLetter ? AppTone.success : AppTone.neutral,
                  ),
            child: autopilotCvList(s),
          ),
        if (!s.available)
          autopilotNotice('Auto-apply is switched off by NidusJob right now.'),
        if (s.pausedReason.isNotEmpty) autopilotNotice('Paused: ${s.pausedReason}'),
        if (live && s.enabled) ...[
          if (s.snoozedUntil != null)
            autopilotNotice('Paused for today. It starts again after midnight.',
                tone: AppTone.brand, icon: Icons.bedtime_outlined),
          const SizedBox(height: AppSpacing.s16),
          OutlinedButton.icon(
            onPressed: _pausing
                ? null
                : () => _run(() => _rule.pauseToday(s.snoozedUntil == null),
                    (v) => _pausing = v),
            icon: Icon(
                s.snoozedUntil == null
                    ? Icons.bedtime_outlined
                    : Icons.play_arrow_rounded,
                size: 18),
            label: Text(s.snoozedUntil == null ? 'Pause for today' : 'Resume now'),
          ),
          const SizedBox(height: AppSpacing.s8),
          OutlinedButton.icon(
            style: OutlinedButton.styleFrom(
              foregroundColor: AppColors.errorText,
              side: BorderSide(color: AppColors.errorText.withValues(alpha: 0.4)),
            ),
            onPressed: _stopping ? null : _confirmStop,
            icon: const Icon(Icons.stop_rounded, size: 18),
            label: const Text('Stop autopilot'),
          ),
        ],
        if (live && !s.enabled && s.available) ...[
          const SizedBox(height: AppSpacing.s16),
          FilledButton.icon(
            onPressed: () => context.push(
                AssistantView.location(ask: autopilotTurnOnAsk)),
            icon: const Icon(Icons.rocket_launch_outlined, size: 18),
            label: const Text('Turn on autopilot'),
          ),
          const SizedBox(height: AppSpacing.s4),
          Text('Nijo opens with the request typed in — you just send it.',
              textAlign: TextAlign.center,
              style: AppText.caption.copyWith(color: AppColors.muted)),
        ],
        if (s.lastRunAt != null) ...[
          const SizedBox(height: AppSpacing.s12),
          Text('Last checked ${whenLabel(s.lastRunAt!)}',
              textAlign: TextAlign.center,
              style: AppText.caption.copyWith(color: AppColors.muted)),
        ],
        if (widget.note != null) ...[
          const SizedBox(height: AppSpacing.s12),
          Text(widget.note!,
              style: AppText.caption.copyWith(color: AppColors.muted)),
        ],
      ],
    );
  }
}

// ── Editors (bottom sheets) ────────────────────────────────────────────────

/// Sheet shell: title, scrollable body, error line, Cancel / Save.
class _EditorSheet extends StatefulWidget {
  final String title;
  final Widget Function(void Function(VoidCallback) setSheet) body;
  final bool Function() canSave;
  final Future<String?> Function() save;

  const _EditorSheet({
    required this.title,
    required this.body,
    required this.canSave,
    required this.save,
  });

  @override
  State<_EditorSheet> createState() => _EditorSheetState();
}

class _EditorSheetState extends State<_EditorSheet> {
  bool _busy = false;
  String? _error;

  Future<void> _save() async {
    setState(() {
      _busy = true;
      _error = null;
    });
    final error = await widget.save();
    if (!mounted) return;
    if (error == null) {
      Navigator.pop(context);
    } else {
      setState(() {
        _busy = false;
        _error = error;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final maxH = MediaQuery.sizeOf(context).height * 0.85;
    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
      child: ConstrainedBox(
        constraints: BoxConstraints(maxHeight: maxH),
        child: AppSheet(
          padding: const EdgeInsets.fromLTRB(
              AppSpacing.s16, AppSpacing.s12, AppSpacing.s16, AppSpacing.s16),
          child: Flexible(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(widget.title, style: AppText.title),
                const SizedBox(height: AppSpacing.s12),
                Flexible(
                  child: SingleChildScrollView(child: widget.body(setState)),
                ),
                if (_error != null) ...[
                  const SizedBox(height: AppSpacing.s8),
                  Text(_error!,
                      style: AppText.label.copyWith(color: AppColors.errorText)),
                ],
                const SizedBox(height: AppSpacing.s16),
                FilledButton(
                  onPressed: _busy || !widget.canSave() ? null : _save,
                  child: _busy
                      ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(
                              strokeWidth: 2, color: AppColors.muted),
                        )
                      : const Text('Save'),
                ),
                const SizedBox(height: AppSpacing.s8),
                OutlinedButton(
                  onPressed: _busy ? null : () => Navigator.pop(context),
                  child: const Text('Cancel'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

Future<void> _openSheet(BuildContext context, Widget sheet) =>
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => sheet,
    );

String _matchHint(int v) => v < 20
    ? 'Very loose — most new jobs will qualify, including poor fits.'
    : v < 45
        ? "Lots of applications, many loose fits — worth checking what was sent."
        : v < 60
            ? 'More applications, looser fit.'
            : v < 75
                ? 'A good balance of how many and how well they fit.'
                : v < 90
                    ? 'Fewer applications, closer fit.'
                    : 'Only near-perfect matches — expect very few.';

/// Minimum match 0–100 (the user's own setting).
Future<void> showMinMatchSheet(
  BuildContext context, {
  required int current,
  required Future<String?> Function(int) onSave,
}) {
  var value = current.clamp(0, 100).toDouble();
  return _openSheet(
    context,
    _EditorSheet(
      title: 'Minimum match',
      canSave: () => value.round() != current,
      save: () => onSave(value.round()),
      body: (set) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text('Only jobs that fit your profile at least this well.',
              style: AppText.label.copyWith(color: AppColors.body)),
          const SizedBox(height: AppSpacing.s16),
          Center(
            child: Text('${value.round()}%',
                style: AppText.display.copyWith(color: AppColors.brand700)),
          ),
          Slider(
            value: value,
            min: 0,
            max: 100,
            divisions: 100,
            label: '${value.round()}%',
            onChanged: (v) => set(() => value = v),
          ),
          Wrap(
            spacing: AppSpacing.s8,
            runSpacing: AppSpacing.s8,
            alignment: WrapAlignment.center,
            children: [
              for (final p in const [50, 60, 70, 80, 90])
                FilterPill(
                  label: '$p%',
                  selected: value.round() == p,
                  onTap: () => set(() => value = p.toDouble()),
                ),
            ],
          ),
          const SizedBox(height: AppSpacing.s12),
          Text(_matchHint(value.round()),
              textAlign: TextAlign.center,
              style: AppText.label.copyWith(color: AppColors.body)),
        ],
      ),
    ),
  );
}

/// Applications per day (1…NidusJob's maximum; the maximum is sent as 0)
/// and how long to run (0 = until stopped).
Future<void> showPaceSheet(
  BuildContext context, {
  required int? ownDailyLimit,
  required int maxDailyLimit,
  required DateTime? activeUntil,
  required Future<String?> Function(int dailyLimit, int? runForDays) onSave,
}) {
  const runOptions = [
    (1, '1 day'),
    (3, '3 days'),
    (7, '1 week'),
    (14, '2 weeks'),
    (30, '1 month'),
    (0, 'Until I stop it'),
  ];
  final cap = maxDailyLimit > 0 ? maxDailyLimit : 50;
  final startPerDay = (ownDailyLimit ?? cap).clamp(1, cap);
  final daysLeft = activeUntil == null
      ? 0
      : (activeUntil.difference(DateTime.now()).inHours / 24).ceil().clamp(0, 9999);
  // -1 = keep the current end date (it isn't one of the options).
  final startRun = runOptions.any((o) => o.$1 == daysLeft) ? daysLeft : (daysLeft > 0 ? -1 : 0);
  var perDay = startPerDay;
  var run = startRun;

  return _openSheet(
    context,
    _EditorSheet(
      title: 'How much and how long',
      canSave: () => perDay != startPerDay || run != startRun,
      save: () => onSave(
        maxDailyLimit > 0 && perDay >= maxDailyLimit ? 0 : perDay,
        run >= 0 ? run : null,
      ),
      body: (set) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text('Applications a day',
              style: AppText.label.copyWith(
                  color: AppColors.title, fontWeight: FontWeight.w600)),
          const SizedBox(height: AppSpacing.s8),
          Row(
            children: [
              IconButton.outlined(
                tooltip: 'Fewer',
                onPressed: perDay > 1 ? () => set(() => perDay--) : null,
                icon: const Icon(Icons.remove_rounded),
              ),
              Expanded(
                child: Column(
                  children: [
                    Text('$perDay', style: AppText.display),
                    if (maxDailyLimit > 0 && perDay >= maxDailyLimit)
                      Text("NidusJob's maximum",
                          style: AppText.caption.copyWith(color: AppColors.muted)),
                  ],
                ),
              ),
              IconButton.outlined(
                tooltip: 'More',
                onPressed: perDay < cap ? () => set(() => perDay++) : null,
                icon: const Icon(Icons.add_rounded),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.s8),
          Wrap(
            spacing: AppSpacing.s8,
            runSpacing: AppSpacing.s8,
            children: [
              for (final p in const [3, 5, 10, 20])
                if (p <= cap)
                  FilterPill(
                    label: '$p a day',
                    selected: perDay == p,
                    onTap: () => set(() => perDay = p),
                  ),
            ],
          ),
          const SizedBox(height: AppSpacing.s16),
          Text('Run for',
              style: AppText.label.copyWith(
                  color: AppColors.title, fontWeight: FontWeight.w600)),
          const SizedBox(height: AppSpacing.s8),
          Wrap(
            spacing: AppSpacing.s8,
            runSpacing: AppSpacing.s8,
            children: [
              if (startRun == -1 && activeUntil != null)
                FilterPill(
                  label: 'Keep: until ${_day(activeUntil)}',
                  selected: run == -1,
                  onTap: () => set(() => run = -1),
                ),
              for (final o in runOptions)
                FilterPill(
                  label: o.$2,
                  selected: run == o.$1,
                  onTap: () => set(() => run = o.$1),
                ),
            ],
          ),
        ],
      ),
    ),
  );
}

/// Kinds of job: titles (matched by meaning, up to 20) and/or categories.
/// Nothing picked = any job above the minimum match.
Future<void> showFocusSheet(
  BuildContext context, {
  required List<String> titles,
  required List<String> categories,
  List<String> suggested = const [],
  required Future<String?> Function(List<String> titles, List<String> categories)
      onSave,
}) {
  const quick = ['AI engineer', 'Software engineer', 'Data analyst',
    'Digital marketing', 'Accountant', 'HR'];
  const maxTitles = 20; // same as the server (assistant/job_focus.py)
  final list = [...titles];
  final cats = {...categories};
  final input = TextEditingController();
  var showAllCats = false;
  bool same() =>
      list.join('|') == titles.join('|') &&
      cats.length == categories.length &&
      cats.containsAll(categories);

  void add(String raw, void Function(VoidCallback) set) {
    final t = raw.replaceAll(RegExp(r'\s+'), ' ').trim();
    if (t.isEmpty || list.length >= maxTitles) return;
    if (list.any((x) => x.toLowerCase() == t.toLowerCase())) return;
    set(() => list.add(t.length > 80 ? t.substring(0, 80) : t));
    input.clear();
  }

  return _openSheet(
    context,
    _EditorSheet(
      title: 'Kinds of job',
      canSave: () => !same(),
      save: () => onSave(list, cats.toList()),
      body: (set) => Consumer(builder: (context, ref, _) {
        final options = ref.watch(jobCategoryOptionsProvider);
        final ideas = <String>{
          for (final q in [...suggested, ...quick])
            if (!list.any((x) => x.toLowerCase() == q.toLowerCase())) q,
        }.take(8).toList();
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              'Matched by meaning — “ML engineer” also finds “machine learning '
              'engineer”. Pick nothing to apply to any job that matches you.',
              style: AppText.label.copyWith(color: AppColors.body),
            ),
            const SizedBox(height: AppSpacing.s12),
            TextField(
              controller: input,
              enabled: list.length < maxTitles,
              textInputAction: TextInputAction.done,
              textCapitalization: TextCapitalization.sentences,
              onSubmitted: (v) => add(v, set),
              decoration: InputDecoration(
                hintText: list.length >= maxTitles
                    ? '$maxTitles titles is the most'
                    : 'Add a job title, e.g. AI engineer',
                suffixIcon: IconButton(
                  tooltip: 'Add',
                  icon: const Icon(Icons.add_rounded),
                  onPressed: () => add(input.text, set),
                ),
              ),
            ),
            if (list.isNotEmpty) ...[
              const SizedBox(height: AppSpacing.s8),
              Wrap(
                spacing: AppSpacing.s4,
                runSpacing: AppSpacing.s4,
                children: [
                  for (final t in list)
                    AppTagChip(label: t, onRemove: () => set(() => list.remove(t))),
                ],
              ),
            ],
            if (ideas.isNotEmpty) ...[
              const SizedBox(height: AppSpacing.s12),
              Text('Ideas',
                  style: AppText.caption.copyWith(color: AppColors.muted)),
              const SizedBox(height: AppSpacing.s4),
              Wrap(
                spacing: AppSpacing.s8,
                runSpacing: AppSpacing.s8,
                children: [
                  for (final q in ideas)
                    FilterPill(
                      label: q,
                      icon: Icons.add_rounded,
                      selected: false,
                      onTap: () => add(q, set),
                    ),
                ],
              ),
            ],
            if (options.value?.isNotEmpty ?? true) ...[
              const SizedBox(height: AppSpacing.s16),
              Text('Categories',
                  style: AppText.label.copyWith(
                      color: AppColors.title, fontWeight: FontWeight.w600)),
              const SizedBox(height: AppSpacing.s8),
            ],
            switch (options) {
              AsyncValue(:final value?) => Wrap(
                  spacing: AppSpacing.s8,
                  runSpacing: AppSpacing.s8,
                  children: [
                    for (final c in showAllCats ? value : value.take(10))
                      FilterPill(
                        label: c.name,
                        selected: cats.contains(c.slug),
                        onTap: () => set(() =>
                            cats.contains(c.slug) ? cats.remove(c.slug) : cats.add(c.slug)),
                      ),
                    if (value.length > 10)
                      FilterPill(
                        label: showAllCats ? 'Show fewer' : '+${value.length - 10} more',
                        selected: false,
                        onTap: () => set(() => showAllCats = !showAllCats),
                      ),
                  ],
                ),
              AsyncValue(:final error?) when !options.isLoading => Text(
                  "Couldn't load categories: $error",
                  style: AppText.caption.copyWith(color: AppColors.errorText)),
              _ => const Padding(
                  padding: EdgeInsets.all(AppSpacing.s8),
                  child: Center(child: CircularProgressIndicator()),
                ),
            },
          ],
        );
      }),
    ),
  );
}

/// One "these jobs → this CV" rule being edited.
class _CvRule {
  final int key;
  final List<String> titles;
  int? resumeId;
  final input = TextEditingController();
  _CvRule(this.key, this.titles, this.resumeId);
}

/// Which CV autopilot sends: a CV for each kind of job (job titles → CV,
/// first match wins) and one for every other job (web: CvRulesEditor).
/// [onSave] gets the proposal change: `cv_routes` plus `use_primary_cv` or
/// `resume_id`.
Future<void> showCvRulesSheet(
  BuildContext context, {
  required AutoApplyData preview,
  required AutopilotOptions options,
  required Future<String?> Function(Map<String, dynamic> change) onSave,
}) {
  const maxRules = 5; // same as the server (assistant/job_focus.py)
  const maxTitles = 20;
  final cvs = options.cvs;
  var nextKey = 0;
  final rules = [
    for (final r in preview.cvRoutes)
      _CvRule(
        nextKey++,
        [...r.titles],
        r.resumeId ?? cvs.where((c) => c.name == r.cv).firstOrNull?.id,
      ),
  ];
  // Null = always the primary CV.
  int? other = preview.cvFollowsPrimary
      ? null
      : cvs.where((c) => c.name == preview.cv).firstOrNull?.id;
  bool incomplete() =>
      rules.any((r) => r.titles.isEmpty || r.resumeId == null);

  void add(_CvRule rule, String raw, void Function(VoidCallback) set) {
    final t = raw.replaceAll(RegExp(r'\s+'), ' ').trim();
    if (t.isEmpty || rule.titles.length >= maxTitles) return;
    if (rule.titles.any((x) => x.toLowerCase() == t.toLowerCase())) return;
    set(() => rule.titles.add(t.length > 80 ? t.substring(0, 80) : t));
    rule.input.clear();
  }

  Widget cvPicker({
    required String label,
    required int? value,
    required bool allowPrimary,
    required ValueChanged<int?> onChanged,
  }) =>
      DropdownButtonFormField<int>(
        initialValue: value ?? (allowPrimary ? -1 : null),
        isExpanded: true,
        decoration: InputDecoration(
          labelText: label,
          prefixIcon: const Icon(Icons.description_outlined, size: 18),
        ),
        hint: const Text('Choose a CV…'),
        items: [
          if (allowPrimary)
            const DropdownMenuItem(
                value: -1, child: Text('Always my primary CV')),
          for (final cv in cvs)
            DropdownMenuItem(
              value: cv.id,
              child: Text('${cv.name}${cv.primary ? ' (primary)' : ''}',
                  maxLines: 1, overflow: TextOverflow.ellipsis),
            ),
        ],
        onChanged: (v) => onChanged(v == -1 ? null : v),
      );

  return _openSheet(
    context,
    _EditorSheet(
      title: 'Which CV to send',
      canSave: () => !incomplete(),
      save: () => onSave({
        'cv_routes': [
          for (final r in rules) {'titles': r.titles, 'resume_id': r.resumeId},
        ],
        if (other == null) 'use_primary_cv': true else 'resume_id': other,
      }),
      body: (set) {
        final picks = <String>{
          for (final t in [...preview.titles, ...options.suggestedTitles])
            if (!rules.any((r) =>
                r.titles.any((x) => x.toLowerCase() == t.toLowerCase())))
              t,
        }.take(6).toList();
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text('A CV for each kind of job',
                style: AppText.label.copyWith(
                    color: AppColors.title, fontWeight: FontWeight.w600)),
            Text(
              "Jobs matching a rule's titles get that CV (matched by "
              'meaning). The first rule that fits wins.',
              style: AppText.caption.copyWith(color: AppColors.muted),
            ),
            for (final (i, r) in rules.indexed)
              Container(
                key: ValueKey(r.key),
                margin: const EdgeInsets.only(top: AppSpacing.s8),
                padding: const EdgeInsets.fromLTRB(
                    AppSpacing.s12, AppSpacing.s4, AppSpacing.s4, AppSpacing.s12),
                decoration: BoxDecoration(
                  color: AppColors.surface,
                  borderRadius: AppRadius.mdAll,
                  border: Border.all(color: AppColors.border),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text('RULE ${i + 1} · FOR THESE JOBS',
                              style: AppText.micro.copyWith(
                                  color: AppColors.muted,
                                  fontWeight: FontWeight.w700,
                                  letterSpacing: 0.6)),
                        ),
                        TextButton.icon(
                          style: TextButton.styleFrom(
                              foregroundColor: AppColors.errorText),
                          onPressed: () => set(() => rules.remove(r)),
                          icon: const Icon(Icons.delete_outline_rounded,
                              size: 16),
                          label: const Text('Remove'),
                        ),
                      ],
                    ),
                    Padding(
                      padding: const EdgeInsets.only(right: AppSpacing.s8),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          if (r.titles.isNotEmpty)
                            Wrap(
                              spacing: AppSpacing.s4,
                              runSpacing: AppSpacing.s4,
                              children: [
                                for (final t in r.titles)
                                  AppTagChip(
                                      label: t,
                                      onRemove: () =>
                                          set(() => r.titles.remove(t))),
                              ],
                            ),
                          TextField(
                            controller: r.input,
                            enabled: r.titles.length < maxTitles,
                            textInputAction: TextInputAction.done,
                            textCapitalization: TextCapitalization.sentences,
                            onSubmitted: (v) => add(r, v, set),
                            decoration: InputDecoration(
                              hintText: r.titles.isEmpty
                                  ? 'Job title, e.g. Data analyst'
                                  : 'Add another title',
                              suffixIcon: IconButton(
                                tooltip: 'Add',
                                icon: const Icon(Icons.add_rounded),
                                onPressed: () => add(r, r.input.text, set),
                              ),
                            ),
                          ),
                          if (picks.isNotEmpty) ...[
                            const SizedBox(height: AppSpacing.s8),
                            Wrap(
                              spacing: AppSpacing.s8,
                              runSpacing: AppSpacing.s8,
                              children: [
                                for (final q in picks)
                                  FilterPill(
                                    label: q,
                                    icon: Icons.add_rounded,
                                    selected: false,
                                    onTap: () => add(r, q, set),
                                  ),
                              ],
                            ),
                          ],
                          const SizedBox(height: AppSpacing.s12),
                          cvPicker(
                            label: 'Send this CV',
                            value: r.resumeId,
                            allowPrimary: false,
                            onChanged: (v) => set(() => r.resumeId = v),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            const SizedBox(height: AppSpacing.s8),
            Align(
              alignment: Alignment.centerLeft,
              child: TextButton.icon(
                onPressed: rules.length >= maxRules
                    ? null
                    : () => set(() => rules.add(_CvRule(nextKey++, [], null))),
                icon: const Icon(Icons.add_rounded, size: 18),
                label: Text(rules.length >= maxRules
                    ? '$maxRules rules is the most'
                    : rules.isEmpty
                        ? 'Add a rule'
                        : 'Add another rule'),
              ),
            ),
            const SizedBox(height: AppSpacing.s12),
            Text(rules.isEmpty ? 'CV for every job' : 'Any other job',
                style: AppText.label.copyWith(
                    color: AppColors.title, fontWeight: FontWeight.w600)),
            const SizedBox(height: AppSpacing.s8),
            cvPicker(
              label: 'Send this CV',
              value: other,
              allowPrimary: true,
              onChanged: (v) => set(() => other = v),
            ),
            if (incomplete()) ...[
              const SizedBox(height: AppSpacing.s8),
              Text('Each rule needs at least one job title and a CV.',
                  style: AppText.caption.copyWith(color: AppColors.warningText)),
            ],
          ],
        );
      },
    ),
  );
}

/// Day group label for activity lists: "Today", "Yesterday", "12 Nov".
String dayGroupLabel(DateTime d) {
  final now = DateTime.now();
  final today = DateTime(now.year, now.month, now.day);
  final day = DateTime(d.year, d.month, d.day);
  final diff = today.difference(day).inDays;
  if (diff == 0) return 'Today';
  if (diff == 1) return 'Yesterday';
  return d.year == now.year ? _day(d) : '${_day(d)} ${d.year}';
}

/// Short time for rows ("3:20 PM").
String timeLabel(DateTime d) => _time(d);

/// Skip reason in words (same labels as apply results).
String decisionReason(AutoApplyDecision d) => d.reason.isEmpty
    ? (d.detail.isEmpty ? '' : d.detail)
    : skipReasonLabel(ApplySkippedItem(reason: d.reason, detail: d.detail));
