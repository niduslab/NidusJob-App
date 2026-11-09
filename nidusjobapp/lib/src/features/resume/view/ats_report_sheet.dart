import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:nidusjob_mobile/src/const/app_colors.dart';
import 'package:nidusjob_mobile/src/const/app_text.dart';
import 'package:nidusjob_mobile/src/const/app_tokens.dart';
import 'package:nidusjob_mobile/src/features/resume/model/ats_report_model.dart';
import 'package:nidusjob_mobile/src/features/resume/model/resume_model.dart';

/// Full ATS report for one resume (port of web AtsReportPanel).
class AtsReportSheet extends StatelessWidget {
  final ResumeModel resume;
  final VoidCallback onRecheck;

  const AtsReportSheet({
    super.key,
    required this.resume,
    required this.onRecheck,
  });

  static Future<void> show(
    BuildContext context, {
    required ResumeModel resume,
    required VoidCallback onRecheck,
  }) =>
      showModalBottomSheet(
        context: context,
        isScrollControlled: true,
        useRootNavigator: true,
        backgroundColor: Colors.transparent,
        builder: (_) => AtsReportSheet(resume: resume, onRecheck: onRecheck),
      );

  @override
  Widget build(BuildContext context) {
    final report = resume.atsReport!;
    final score = report.totalScore ?? 0;
    final grade = atsGrade(score);
    final fixes = report.topFixes;

    return DraggableScrollableSheet(
      initialChildSize: 0.92,
      minChildSize: 0.5,
      maxChildSize: 0.95,
      expand: false,
      builder: (_, scroll) => Container(
        decoration: const BoxDecoration(
          color: AppColors.canvas,
          borderRadius: BorderRadius.vertical(top: Radius.circular(AppRadius.lg)),
        ),
        child: ListView(
          controller: scroll,
          padding: EdgeInsets.fromLTRB(AppSpacing.s16, AppSpacing.s8,
              AppSpacing.s16, AppSpacing.s24 + MediaQuery.viewPaddingOf(context).bottom),
          children: [
            Center(
              child: Container(
                width: 40,
                height: 4,
                margin: const EdgeInsets.only(bottom: AppSpacing.s16),
                decoration: const BoxDecoration(
                  color: AppColors.borderStrong,
                  borderRadius: AppRadius.fullAll,
                ),
              ),
            ),
            Text('ATS report', style: AppText.headline),
            const SizedBox(height: 2),
            Text(
              resume.displayName,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: AppText.caption,
            ),
            const SizedBox(height: AppSpacing.s12),
            // ── Score ──
            Container(
              padding: const EdgeInsets.all(AppSpacing.s16),
              decoration: _cardDecoration,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: [
                      Text.rich(
                        TextSpan(
                          children: [
                            TextSpan(
                              text: '${score.round()}',
                              style: AppText.display
                                  .copyWith(color: AppColors.title),
                            ),
                            TextSpan(text: ' / 100', style: AppText.caption),
                          ],
                        ),
                      ),
                      const SizedBox(width: AppSpacing.s12),
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: AppSpacing.s8, vertical: 2),
                        decoration: BoxDecoration(
                          color: grade.soft,
                          borderRadius: AppRadius.smAll,
                        ),
                        child: Text(
                          grade.label,
                          style: AppText.label.copyWith(
                            color: grade.color,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: AppSpacing.s12),
                  ClipRRect(
                    borderRadius: AppRadius.fullAll,
                    child: LinearProgressIndicator(
                      value: (score / 100).clamp(0.0, 1.0),
                      minHeight: 6,
                      color: grade.color,
                      backgroundColor: AppColors.sunken,
                    ),
                  ),
                  const SizedBox(height: AppSpacing.s12),
                  Text(grade.summary, style: AppText.body),
                  if (report.capsApplied.isNotEmpty) ...[
                    const SizedBox(height: AppSpacing.s8),
                    Text(
                      'Score held back by: '
                      '${report.capsApplied.join(', ').toLowerCase()}',
                      style: AppText.caption.copyWith(color: AppColors.errorText),
                    ),
                  ],
                  const SizedBox(height: AppSpacing.s8),
                  Row(
                    children: [
                      if (report.analyzedAt != null)
                        Expanded(
                          child: Text(
                            'Checked ${DateFormat('d MMM y, h:mm a').format(report.analyzedAt!)}',
                            style: AppText.caption,
                          ),
                        )
                      else
                        const Spacer(),
                      TextButton.icon(
                        onPressed: () {
                          Navigator.pop(context);
                          onRecheck();
                        },
                        icon: const Icon(Icons.refresh_rounded, size: 18),
                        label: const Text('Check again'),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            if (report.categories.isNotEmpty)
              _Card(
                title: 'Breakdown',
                subtitle: 'Tap a category to see every check.',
                child: Column(
                  children: [
                    for (final c in report.categories)
                      _CategoryTile(
                        category: c,
                        last: c == report.categories.last,
                        checks: report.checks
                            .where((k) => k.category == c.key)
                            .toList(),
                      ),
                  ],
                ),
              ),
            _Card(
              title: 'Top fixes',
              child: fixes.isEmpty
                  ? Row(
                      children: [
                        const Icon(Icons.check_circle_rounded,
                            color: AppColors.success),
                        const SizedBox(width: AppSpacing.s12),
                        Expanded(
                          child: Text(
                            'Nothing left to fix — this resume passes every '
                            'check.',
                            style: AppText.body,
                          ),
                        ),
                      ],
                    )
                  : Column(
                      children: [
                        for (final f in fixes.take(6)) _FixTile(check: f),
                      ],
                    ),
            ),
            if (report.highlights.isNotEmpty)
              _Card(
                title: "What's working",
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    for (final h in report.highlights)
                      Padding(
                        padding: const EdgeInsets.symmetric(
                            vertical: AppSpacing.s4),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Padding(
                              padding: EdgeInsets.only(top: 2),
                              child: Icon(Icons.check_rounded,
                                  size: 18, color: AppColors.success),
                            ),
                            const SizedBox(width: AppSpacing.s8),
                            Expanded(child: Text(h, style: AppText.body)),
                          ],
                        ),
                      ),
                  ],
                ),
              ),
            if (report.stats.isNotEmpty) _StatsCard(stats: report.stats),
            if (report.skills.isNotEmpty)
              _Card(
                title: 'Skills an ATS will find',
                subtitle: 'Filled = also used in your experience',
                child: Wrap(
                  spacing: AppSpacing.s8,
                  runSpacing: AppSpacing.s8,
                  children: [
                    for (final s in report.skills)
                      _SkillChip(
                        skill: s,
                        backed: report.skillsBacked
                            .map((e) => e.toLowerCase())
                            .contains(s.toLowerCase()),
                      ),
                  ],
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _CategoryTile extends StatefulWidget {
  final AtsCategory category;
  final List<AtsCheck> checks;
  final bool last;
  const _CategoryTile({
    required this.category,
    required this.checks,
    this.last = false,
  });

  @override
  State<_CategoryTile> createState() => _CategoryTileState();
}

class _CategoryTileState extends State<_CategoryTile> {
  bool _open = false;

  @override
  Widget build(BuildContext context) {
    final c = widget.category;
    final color = atsRatioColor(c.score, c.maxScore);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        InkWell(
          onTap: widget.checks.isEmpty
              ? null
              : () => setState(() => _open = !_open),
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: AppSpacing.s12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        c.label,
                        style: AppText.body.copyWith(
                          color: AppColors.title,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                    Text(
                      '${c.score.round()}/${c.maxScore.round()}',
                      style: AppText.label.copyWith(
                        color: AppColors.title,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    if (widget.checks.isNotEmpty)
                      Icon(
                        _open
                            ? Icons.expand_less_rounded
                            : Icons.expand_more_rounded,
                        size: 20,
                        color: AppColors.muted,
                      ),
                  ],
                ),
                const SizedBox(height: AppSpacing.s8),
                ClipRRect(
                  borderRadius: AppRadius.fullAll,
                  child: LinearProgressIndicator(
                    value: c.maxScore > 0 ? c.score / c.maxScore : 0,
                    minHeight: 6,
                    color: color,
                    backgroundColor: AppColors.sunken,
                  ),
                ),
                if (c.description.isNotEmpty) ...[
                  const SizedBox(height: AppSpacing.s4),
                  Text(c.description, style: AppText.caption),
                ],
              ],
            ),
          ),
        ),
        if (_open)
          Padding(
            padding: const EdgeInsets.only(bottom: AppSpacing.s8),
            child: Column(
              children: [
                for (final k in widget.checks)
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: AppSpacing.s4),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Padding(
                          padding: const EdgeInsets.only(top: 1),
                          child: Icon(
                            k.passed
                                ? Icons.check_circle_outline_rounded
                                : Icons.error_outline_rounded,
                            size: 18,
                            color: k.passed
                                ? AppColors.success
                                : atsRatioColor(k.score, k.maxScore),
                          ),
                        ),
                        const SizedBox(width: AppSpacing.s8),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(k.label,
                                  style: AppText.label.copyWith(
                                    color: AppColors.title,
                                    fontWeight: FontWeight.w600,
                                  )),
                              if (k.message.isNotEmpty)
                                Text(k.message,
                                    style: AppText.caption
                                        .copyWith(color: AppColors.body)),
                            ],
                          ),
                        ),
                        const SizedBox(width: AppSpacing.s8),
                        Text(
                          '${k.score.round()}/${k.maxScore.round()}',
                          style: AppText.caption,
                        ),
                      ],
                    ),
                  ),
              ],
            ),
          ),
        if (!widget.last) const Divider(height: 1),
      ],
    );
  }
}

class _FixTile extends StatelessWidget {
  final AtsCheck check;
  const _FixTile({required this.check});

  @override
  Widget build(BuildContext context) {
    final critical = check.severity == 'critical';
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: AppSpacing.s8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            constraints: const BoxConstraints(minWidth: 36),
            alignment: Alignment.center,
            padding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.s4, vertical: 2),
            decoration: BoxDecoration(
              color: critical ? AppColors.errorSoft : AppColors.sunken,
              borderRadius: AppRadius.smAll,
            ),
            child: Text(
              '+${check.lost.round()}',
              style: AppText.caption.copyWith(
                fontWeight: FontWeight.w600,
                color: critical ? AppColors.errorText : AppColors.title,
              ),
            ),
          ),
          const SizedBox(width: AppSpacing.s12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(check.label,
                    style: AppText.label.copyWith(
                      color: AppColors.title,
                      fontWeight: FontWeight.w600,
                    )),
                const SizedBox(height: 2),
                Text(check.tip,
                    style: AppText.caption.copyWith(color: AppColors.body)),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _StatsCard extends StatelessWidget {
  final Map<String, dynamic> stats;
  const _StatsCard({required this.stats});

  @override
  Widget build(BuildContext context) {
    final items = [
      ('Words', stats['word_count'], '400–900 is ideal'),
      ('Pages', stats['page_count'], '1–2 pages'),
      ('Achievements', stats['statements'], 'bullet points'),
      ('With numbers', stats['quantified_statements'], 'measurable results'),
      ('Skills found', stats['skills_found'], 'in your skills list'),
    ].where((e) => e.$2 != null).toList();
    if (items.isEmpty) return const SizedBox.shrink();
    return _Card(
      title: 'Stats',
      child: Column(
        children: [
          for (final (label, value, hint) in items)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: AppSpacing.s4),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(label,
                            style: AppText.label.copyWith(
                              color: AppColors.title,
                              fontWeight: FontWeight.w600,
                            )),
                        Text(hint, style: AppText.caption),
                      ],
                    ),
                  ),
                  Text('$value', style: AppText.title),
                ],
              ),
            ),
        ],
      ),
    );
  }
}

class _SkillChip extends StatelessWidget {
  final String skill;
  final bool backed;
  const _SkillChip({required this.skill, required this.backed});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
      decoration: BoxDecoration(
        color: backed ? AppColors.brand50 : AppColors.surface,
        borderRadius: AppRadius.smAll,
        border: Border.all(
            color: backed ? AppColors.brand600 : AppColors.borderStrong),
      ),
      child: Text(
        skill,
        style: AppText.label.copyWith(
          color: backed ? AppColors.brand950 : AppColors.body,
          fontWeight: backed ? FontWeight.w600 : FontWeight.w500,
        ),
      ),
    );
  }
}

class _Card extends StatelessWidget {
  final String title;
  final String? subtitle;
  final Widget child;

  const _Card({required this.title, this.subtitle, required this.child});

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(top: AppSpacing.s12),
      padding: const EdgeInsets.all(AppSpacing.s16),
      decoration: _cardDecoration,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title, style: AppText.title),
          if (subtitle != null)
            Padding(
              padding: const EdgeInsets.only(top: 2),
              child: Text(subtitle!, style: AppText.caption),
            ),
          const SizedBox(height: AppSpacing.s8),
          child,
        ],
      ),
    );
  }
}

/// Design-system card: `surface` + border + `shadow-card`, `radius-lg`.
final _cardDecoration = BoxDecoration(
  color: AppColors.surface,
  borderRadius: AppRadius.lgAll,
  border: Border.all(color: AppColors.border),
  boxShadow: AppShadows.card,
);
