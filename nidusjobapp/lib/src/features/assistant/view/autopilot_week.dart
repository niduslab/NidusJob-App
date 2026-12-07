import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:nidusjob_mobile/src/const/app_colors.dart';
import 'package:nidusjob_mobile/src/const/app_text.dart';
import 'package:nidusjob_mobile/src/const/app_tokens.dart';
import 'package:nidusjob_mobile/src/features/assistant/model/autopilot_models.dart';
import 'package:nidusjob_mobile/src/features/assistant/view/nijo_widgets.dart';

/// The last 7 days of autopilot: a bar per day; tap one to see what was
/// sent and when (web: AutopilotWeek).
class AutopilotWeek extends StatefulWidget {
  final List<AutoApplyDay> week;
  const AutopilotWeek({super.key, required this.week});

  @override
  State<AutopilotWeek> createState() => _AutopilotWeekState();
}

class _AutopilotWeekState extends State<AutopilotWeek> {
  /// The day whose jobs are listed: starts on the latest day with any.
  late String? _open = widget.week.reversed
      .where((d) => d.count > 0)
      .map((d) => d.date)
      .firstOrNull;

  static String _longDay(AutoApplyDay d) {
    final day = d.day;
    return day == null ? d.date : DateFormat('EEEE, d MMM').format(day);
  }

  @override
  Widget build(BuildContext context) {
    final week = widget.week;
    final today = week.lastOrNull?.date;
    final most = math.max(1, week.fold<int>(0, (m, d) => math.max(m, d.count)));
    final total = week.fold<int>(0, (s, d) => s + d.count);
    final shown = week.where((d) => d.date == _open && d.count > 0).firstOrNull;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            const Icon(Icons.calendar_month_outlined,
                size: 16, color: AppColors.brand700),
            const SizedBox(width: AppSpacing.s4),
            Expanded(
              child: Semantics(
                header: true,
                child: Text('This week',
                    style: AppText.label.copyWith(
                        color: AppColors.title, fontWeight: FontWeight.w600)),
              ),
            ),
            Text('$total application${total == 1 ? '' : 's'}',
                style: AppText.caption.copyWith(color: AppColors.muted)),
          ],
        ),
        const SizedBox(height: AppSpacing.s8),
        SizedBox(
          height: 104,
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              for (final d in week)
                Expanded(
                  child: _DayBar(
                    day: d,
                    today: d.date == today,
                    selected: d.date == _open,
                    height: d.count > 0 ? 18 + (d.count / most * 46).round() : 6,
                    label: '${_longDay(d)}: ${d.count} '
                        'application${d.count == 1 ? '' : 's'}',
                    onTap: d.count > 0
                        ? () => setState(
                            () => _open = _open == d.date ? null : d.date)
                        : null,
                  ),
                ),
            ],
          ),
        ),
        if (shown != null)
          Container(
            margin: const EdgeInsets.only(top: AppSpacing.s8),
            padding: const EdgeInsets.all(AppSpacing.s12),
            decoration: BoxDecoration(
              color: AppColors.sunken,
              borderRadius: AppRadius.mdAll,
              border: Border.all(color: AppColors.border),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(_longDay(shown).toUpperCase(),
                    style: AppText.micro.copyWith(
                        color: AppColors.muted,
                        fontWeight: FontWeight.w700,
                        letterSpacing: 0.6)),
                for (final job in shown.jobs) _SentJob(job: job),
                if (shown.count > shown.jobs.length)
                  Padding(
                    padding: const EdgeInsets.only(top: AppSpacing.s4),
                    child: Text('…and ${shown.count - shown.jobs.length} more',
                        style: AppText.caption.copyWith(color: AppColors.muted)),
                  ),
              ],
            ),
          ),
      ],
    );
  }
}

class _DayBar extends StatelessWidget {
  final AutoApplyDay day;
  final bool today;
  final bool selected;
  final int height;
  final String label;
  final VoidCallback? onTap;
  const _DayBar({
    required this.day,
    required this.today,
    required this.selected,
    required this.height,
    required this.label,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final has = day.count > 0;
    return Semantics(
      button: has,
      selected: selected,
      label: label,
      excludeSemantics: true,
      child: InkWell(
        onTap: onTap,
        borderRadius: AppRadius.mdAll,
        child: Padding(
          padding: const EdgeInsets.only(bottom: AppSpacing.s4),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.end,
            children: [
              Text(has ? '${day.count}' : '',
                  style: AppText.micro.copyWith(
                      color: AppColors.brand700,
                      fontWeight: FontWeight.w700,
                      fontFeatures: const [FontFeature.tabularFigures()])),
              const SizedBox(height: 2),
              AnimatedContainer(
                duration: const Duration(milliseconds: 300),
                width: 26,
                height: height.toDouble(),
                decoration: BoxDecoration(
                  gradient: has
                      ? const LinearGradient(
                          begin: Alignment.topCenter,
                          end: Alignment.bottomCenter,
                          colors: [AppColors.brand600, AppColors.brand700],
                        )
                      : null,
                  color: has ? null : AppColors.border,
                  borderRadius: AppRadius.smAll,
                  border: selected
                      ? Border.all(color: AppColors.brand950, width: 2)
                      : null,
                ),
              ),
              const SizedBox(height: AppSpacing.s4),
              Text(today ? 'Today' : day.weekday,
                  maxLines: 1,
                  overflow: TextOverflow.clip,
                  style: AppText.micro.copyWith(
                      color: today ? AppColors.brand950 : AppColors.muted,
                      fontWeight: today ? FontWeight.w700 : FontWeight.w500)),
            ],
          ),
        ),
      ),
    );
  }
}

/// "3:40 PM  Senior React Developer / Acme · 86% match · Autopilot".
class _SentJob extends ConsumerWidget {
  final AutoApplyDecision job;
  const _SentJob({required this.job});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final at = job.at;
    return InkWell(
      onTap: job.url.isEmpty && job.jobId == null
          ? null
          : () => openAssistantLink(context, ref, job.url, jobId: job.jobId),
      borderRadius: AppRadius.smAll,
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 44),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: AppSpacing.s4),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SizedBox(
                width: 64,
                child: Text(at == null ? '' : DateFormat.jm().format(at),
                    style: AppText.caption.copyWith(
                        color: AppColors.muted,
                        fontFeatures: const [FontFeature.tabularFigures()])),
              ),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(job.title.isEmpty ? 'A job' : job.title,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: AppText.label.copyWith(
                            color: AppColors.title,
                            fontWeight: FontWeight.w600)),
                    Text(
                      [
                        if (job.company.isNotEmpty) job.company,
                        if (job.match != null && job.match! > 0)
                          '${job.match}% match',
                        job.source == 'rule' ? 'Autopilot' : 'Chat',
                      ].join(' · '),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppText.caption.copyWith(color: AppColors.muted),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
