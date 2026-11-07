import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:nidusjob_mobile/src/const/app_colors.dart';
import 'package:nidusjob_mobile/src/features/resume/model/ats_report_model.dart';
import 'package:nidusjob_mobile/src/features/resume/model/resume_model.dart';

const _brand = Color(0xFF004744);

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
          color: Color(0xFFF8F9FA),
          borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
        ),
        child: ListView(
          controller: scroll,
          padding: EdgeInsets.fromLTRB(
              16, 10, 16, 24 + MediaQuery.viewPaddingOf(context).bottom),
          children: [
            Center(
              child: Container(
                width: 40,
                height: 4,
                margin: const EdgeInsets.only(bottom: 14),
                decoration: BoxDecoration(
                  color: AppColors.grey300,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
            Text(
              resume.displayName,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(fontSize: 13, color: AppColors.grey600),
            ),
            const SizedBox(height: 8),
            // ── Score hero ──
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: [grade.soft, Colors.white],
                  begin: Alignment.topLeft,
                  end: const Alignment(0.2, 1),
                ),
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: AppColors.grey200),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.baseline,
                    textBaseline: TextBaseline.alphabetic,
                    children: [
                      Text(
                        '${score.round()}',
                        style: TextStyle(
                          fontSize: 44,
                          fontWeight: FontWeight.w800,
                          color: grade.color,
                        ),
                      ),
                      Text(' / 100',
                          style: TextStyle(
                              fontSize: 14, color: AppColors.grey500)),
                      const SizedBox(width: 10),
                      Text(
                        grade.label,
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.w800,
                          color: grade.color,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Text(grade.summary,
                      style: TextStyle(
                          fontSize: 13,
                          height: 1.45,
                          color: AppColors.grey700)),
                  if (report.capsApplied.isNotEmpty) ...[
                    const SizedBox(height: 8),
                    Text(
                      'Score held back by: '
                      '${report.capsApplied.join(', ').toLowerCase()}',
                      style: TextStyle(
                          fontSize: 12, color: Colors.red.shade700),
                    ),
                  ],
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      if (report.analyzedAt != null)
                        Expanded(
                          child: Text(
                            'Checked ${DateFormat('d MMM y, h:mm a').format(report.analyzedAt!)}',
                            style: TextStyle(
                                fontSize: 11, color: AppColors.grey500),
                          ),
                        )
                      else
                        const Spacer(),
                      TextButton.icon(
                        onPressed: () {
                          Navigator.pop(context);
                          onRecheck();
                        },
                        icon: const Icon(Icons.refresh_rounded, size: 16),
                        label: const Text('Re-check'),
                        style: TextButton.styleFrom(foregroundColor: _brand),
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
                            color: Color(0xFF16A34A)),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            'Nothing left to fix — this resume passes every '
                            'check.',
                            style: TextStyle(
                                fontSize: 13, color: AppColors.grey700),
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
                        padding: const EdgeInsets.symmetric(vertical: 4),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Icon(Icons.check_rounded,
                                size: 16, color: Color(0xFF16A34A)),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(h,
                                  style: TextStyle(
                                      fontSize: 13,
                                      color: AppColors.grey700)),
                            ),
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
                  spacing: 6,
                  runSpacing: 6,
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
  const _CategoryTile({required this.category, required this.checks});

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
            padding: const EdgeInsets.symmetric(vertical: 8),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        c.label,
                        style: const TextStyle(
                            fontSize: 14, fontWeight: FontWeight.w600),
                      ),
                    ),
                    Text(
                      '${c.score.round()}/${c.maxScore.round()}',
                      style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w700,
                          color: color),
                    ),
                    if (widget.checks.isNotEmpty)
                      Icon(
                        _open
                            ? Icons.expand_less_rounded
                            : Icons.expand_more_rounded,
                        size: 18,
                        color: AppColors.grey400,
                      ),
                  ],
                ),
                const SizedBox(height: 6),
                ClipRRect(
                  borderRadius: BorderRadius.circular(3),
                  child: LinearProgressIndicator(
                    value: c.maxScore > 0 ? c.score / c.maxScore : 0,
                    minHeight: 6,
                    color: color,
                    backgroundColor: AppColors.grey100,
                  ),
                ),
                if (c.description.isNotEmpty) ...[
                  const SizedBox(height: 4),
                  Text(c.description,
                      style:
                          TextStyle(fontSize: 11, color: AppColors.grey500)),
                ],
              ],
            ),
          ),
        ),
        if (_open)
          Padding(
            padding: const EdgeInsets.only(left: 4, bottom: 6),
            child: Column(
              children: [
                for (final k in widget.checks)
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 4),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Icon(
                          k.passed
                              ? Icons.check_circle_outline_rounded
                              : Icons.error_outline_rounded,
                          size: 16,
                          color: k.passed
                              ? const Color(0xFF16A34A)
                              : atsRatioColor(k.score, k.maxScore),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(k.label,
                                  style: const TextStyle(
                                      fontSize: 13,
                                      fontWeight: FontWeight.w600)),
                              if (k.message.isNotEmpty)
                                Text(k.message,
                                    style: TextStyle(
                                        fontSize: 12,
                                        color: AppColors.grey600)),
                            ],
                          ),
                        ),
                        Text(
                          '${k.score.round()}/${k.maxScore.round()}',
                          style: TextStyle(
                              fontSize: 12, color: AppColors.grey500),
                        ),
                      ],
                    ),
                  ),
              ],
            ),
          ),
        const Divider(height: 1),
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
      padding: const EdgeInsets.symmetric(vertical: 7),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
            decoration: BoxDecoration(
              color: critical ? const Color(0xFFFEE2E2) : const Color(0xFFE6F7F1),
              borderRadius: BorderRadius.circular(6),
            ),
            child: Text(
              '+${check.lost.round()}',
              style: TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w800,
                color: critical ? const Color(0xFFB91C1C) : _brand,
              ),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(check.label,
                    style: const TextStyle(
                        fontSize: 13, fontWeight: FontWeight.w700)),
                const SizedBox(height: 2),
                Text(check.tip,
                    style: TextStyle(
                        fontSize: 12, height: 1.4, color: AppColors.grey600)),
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
              padding: const EdgeInsets.symmetric(vertical: 5),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(label,
                            style: const TextStyle(
                                fontSize: 13, fontWeight: FontWeight.w600)),
                        Text(hint,
                            style: TextStyle(
                                fontSize: 11, color: AppColors.grey500)),
                      ],
                    ),
                  ),
                  Text(
                    '$value',
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w800,
                      color: AppColors.black87,
                    ),
                  ),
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
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: backed ? _brand : Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: backed ? _brand : AppColors.grey400),
      ),
      child: Text(
        skill,
        style: TextStyle(
          fontSize: 12,
          fontWeight: FontWeight.w600,
          color: backed ? Colors.white : AppColors.grey700,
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
      margin: const EdgeInsets.only(top: 12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.grey200),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title,
              style: const TextStyle(
                  fontSize: 15, fontWeight: FontWeight.w800)),
          if (subtitle != null)
            Padding(
              padding: const EdgeInsets.only(top: 2),
              child: Text(subtitle!,
                  style: TextStyle(fontSize: 12, color: AppColors.grey500)),
            ),
          const SizedBox(height: 10),
          child,
        ],
      ),
    );
  }
}
