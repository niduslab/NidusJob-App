import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:nidusjob_mobile/src/const/app_colors.dart';
import 'package:nidusjob_mobile/src/const/app_text.dart';
import 'package:nidusjob_mobile/src/const/app_tokens.dart';
import 'package:nidusjob_mobile/src/features/assistant/model/nijo_extras_models.dart';
import 'package:nidusjob_mobile/src/features/assistant/provider/nijo_extras_provider.dart';
import 'package:nidusjob_mobile/src/features/assistant/view/mock_interview_view.dart';
import 'package:nidusjob_mobile/src/features/assistant/view/nijo_widgets.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// On interview day (or the day before): when it starts, the join link, a
/// checklist the user ticks off (saved), company facts and questions they
/// may ask (web: InterviewDayCard). Nothing when no interview is coming up.
class InterviewDayCard extends ConsumerStatefulWidget {
  /// "Help me prepare for my interview with …" — sent to Nijo.
  final ValueChanged<String> onPrepare;
  final EdgeInsetsGeometry padding;

  const InterviewDayCard({
    super.key,
    required this.onPrepare,
    this.padding = const EdgeInsets.only(top: AppSpacing.s16),
  });

  @override
  ConsumerState<InterviewDayCard> createState() => _InterviewDayCardState();
}

class _InterviewDayCardState extends ConsumerState<InterviewDayCard> {
  Timer? _tick;
  Set<int> _checks = {};
  int? _checksFor;

  @override
  void initState() {
    super.initState();
    // Keeps "Starts in …" current.
    _tick = Timer.periodic(const Duration(seconds: 30), (_) {
      if (mounted) setState(() {});
    });
  }

  @override
  void dispose() {
    _tick?.cancel();
    super.dispose();
  }

  static String _key(int id) => 'nj-ivday-$id';

  Future<void> _loadChecks(int id) async {
    _checksFor = id;
    try {
      final p = await SharedPreferences.getInstance();
      final saved = p.getStringList(_key(id)) ?? const [];
      if (!mounted || _checksFor != id) return;
      setState(() => _checks = saved.map(int.tryParse).whereType<int>().toSet());
    } catch (_) {}
  }

  Future<void> _toggle(int? id, int i) async {
    setState(() {
      _checks = {..._checks};
      if (!_checks.remove(i)) _checks.add(i);
    });
    if (id == null) return;
    try {
      final p = await SharedPreferences.getInstance();
      await p.setStringList(_key(id), [for (final c in _checks) '$c']);
    } catch (_) {}
  }

  static List<String> _checklist(InterviewDay d) => [
        d.link != null
            ? 'Test your mic, camera and internet'
            : 'Plan your route — arrive 10 minutes early',
        'Read about ${d.company ?? 'the company'}',
        'Practise a few answers with Nijo',
        'Have your CV and 2 questions for them ready',
        d.link != null ? 'Join 5 minutes early' : 'Bring a printed CV',
      ];

  static String? _until(DateTime? startsAt) {
    if (startsAt == null) return null;
    final mins = startsAt.difference(DateTime.now()).inMinutes;
    if (mins <= 0) return 'Starting now';
    if (mins < 60) return 'Starts in $mins min';
    final h = mins ~/ 60, m = mins % 60;
    if (h >= 24) return null; // "Tomorrow" already says it.
    return 'Starts in $h h${m > 0 ? ' $m min' : ''}';
  }

  @override
  Widget build(BuildContext context) {
    final d = ref.watch(interviewDayProvider).value;
    if (d == null) return const SizedBox.shrink();
    final id = d.invitationId;
    if (id != null && id != _checksFor) _loadChecks(id);

    final who = [if (d.job != null) d.job!, if (d.company != null) d.company!]
        .join(' at ');
    final until = _until(d.startsAt);
    final items = _checklist(d);
    final done = items.indexed.where((e) => _checks.contains(e.$1)).length;
    final facts = d.companyFacts;
    final link = d.link;

    return Padding(
      padding: widget.padding,
      child: Container(
        padding: const EdgeInsets.all(AppSpacing.s16),
        decoration: BoxDecoration(
          color: AppColors.brand50,
          borderRadius: AppRadius.lgAll,
          border: Border.all(color: AppColors.brand600.withValues(alpha: 0.3)),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // ── When and what ──
            Semantics(
              header: true,
              child: Row(
                children: [
                  const Icon(Icons.event_available_outlined,
                      size: 16, color: AppColors.brand700),
                  const SizedBox(width: AppSpacing.s4),
                  Text(d.today ? 'INTERVIEW DAY' : 'INTERVIEW TOMORROW',
                      style: AppText.micro.copyWith(
                          color: AppColors.brand700,
                          fontWeight: FontWeight.w700,
                          letterSpacing: 0.8)),
                ],
              ),
            ),
            const SizedBox(height: AppSpacing.s4),
            Text(who.isNotEmpty ? who : d.title, style: AppText.subtitle),
            const SizedBox(height: 2),
            Text.rich(
              TextSpan(children: [
                TextSpan(
                    text: [
                  if (d.time.isNotEmpty) d.time,
                  ?d.how,
                  if (d.minutes != null) '${d.minutes} min',
                ].join(' · ')),
                if (until != null) ...[
                  const TextSpan(text: ' · '),
                  TextSpan(
                      text: until,
                      style: const TextStyle(fontWeight: FontWeight.w700)),
                ],
              ]),
              style: AppText.caption.copyWith(color: AppColors.body),
            ),
            if (d.location != null && link == null) ...[
              const SizedBox(height: 2),
              Text(d.location!,
                  style: AppText.caption.copyWith(color: AppColors.muted)),
            ],
            const SizedBox(height: AppSpacing.s12),
            Wrap(
              spacing: AppSpacing.s8,
              runSpacing: AppSpacing.s8,
              children: [
                if (link != null)
                  FilledButton.icon(
                    onPressed: () => openAssistantLink(context, ref, link),
                    icon: const Icon(Icons.videocam_outlined, size: 18),
                    label: const Text('Join interview'),
                  ),
                OutlinedButton.icon(
                  onPressed: () =>
                      context.push(MockInterviewView.location(jobId: d.jobId)),
                  icon: const Icon(Icons.record_voice_over_outlined, size: 18),
                  label: const Text('Practise with Nijo'),
                ),
                TextButton(
                  onPressed: () => widget.onPrepare(
                      'Help me prepare for my interview${d.company != null ? ' with ${d.company}' : ''}'),
                  child: const Text('Help me prepare'),
                ),
              ],
            ),

            // ── Checklist ──
            const SizedBox(height: AppSpacing.s12),
            Text('Your checklist · $done/${items.length}',
                style: AppText.label.copyWith(
                    color: AppColors.title, fontWeight: FontWeight.w600)),
            for (final (i, item) in items.indexed)
              _CheckRow(
                text: item,
                done: _checks.contains(i),
                onTap: () => _toggle(id, i),
              ),

            // ── Company facts ──
            if (facts != null && facts.hasAny) ...[
              const SizedBox(height: AppSpacing.s12),
              Row(
                children: [
                  const Icon(Icons.business_outlined,
                      size: 16, color: AppColors.title),
                  const SizedBox(width: AppSpacing.s4),
                  Expanded(
                    child: Text('About ${facts.name}',
                        style: AppText.label.copyWith(
                            color: AppColors.title,
                            fontWeight: FontWeight.w600)),
                  ),
                ],
              ),
              if (facts.line.isNotEmpty)
                Padding(
                  padding: const EdgeInsets.only(top: 2),
                  child: Text(facts.line,
                      style: AppText.caption.copyWith(color: AppColors.body)),
                ),
              if (facts.about != null)
                Padding(
                  padding: const EdgeInsets.only(top: 2),
                  child: Text(facts.about!,
                      maxLines: 3,
                      overflow: TextOverflow.ellipsis,
                      style: AppText.caption.copyWith(color: AppColors.muted)),
                ),
            ],

            // ── Likely questions ──
            if (d.questions.isNotEmpty) ...[
              const SizedBox(height: AppSpacing.s12),
              Text('They may ask',
                  style: AppText.label.copyWith(
                      color: AppColors.title, fontWeight: FontWeight.w600)),
              for (final q in d.questions.take(5))
                Padding(
                  padding: const EdgeInsets.only(top: AppSpacing.s4),
                  child: Text('• $q',
                      style: AppText.caption.copyWith(color: AppColors.body)),
                ),
            ],
          ],
        ),
      ),
    );
  }
}

/// A tickable checklist line (44px tall).
class _CheckRow extends StatelessWidget {
  final String text;
  final bool done;
  final VoidCallback onTap;
  const _CheckRow({required this.text, required this.done, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return Semantics(
      checked: done,
      label: text,
      excludeSemantics: true,
      child: InkWell(
        onTap: onTap,
        borderRadius: AppRadius.smAll,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 44),
          child: Row(
            children: [
              AnimatedContainer(
                duration: const Duration(milliseconds: 150),
                width: 20,
                height: 20,
                decoration: BoxDecoration(
                  color: done ? AppColors.brand700 : AppColors.surface,
                  borderRadius: AppRadius.smAll,
                  border: Border.all(
                      color: done ? AppColors.brand700 : AppColors.borderStrong,
                      width: 1.5),
                ),
                child: done
                    ? const Icon(Icons.check_rounded,
                        size: 14, color: AppColors.surface)
                    : null,
              ),
              const SizedBox(width: AppSpacing.s8),
              Expanded(
                child: Text(
                  text,
                  style: AppText.label.copyWith(
                    color: done ? AppColors.subtle : AppColors.title,
                    decoration: done ? TextDecoration.lineThrough : null,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
