import 'package:flutter/material.dart';
import 'package:nidusjob_mobile/src/const/app_colors.dart';
import 'package:nidusjob_mobile/src/const/app_text.dart';
import 'package:nidusjob_mobile/src/const/app_tokens.dart';
import 'package:nidusjob_mobile/src/features/jobs/model/job_model.dart';
import 'package:nidusjob_mobile/src/widgets/save_icon_button.dart';

/// The job row used in every list (design system: JobCard).
///
/// Logo · title (2 lines) · company · save button; then fact chips; then
/// location + posted time; optional skills; footer with match % and
/// applicant count. The whole card is the tap target.
class JobCard extends StatelessWidget {
  final JobModel job;
  final VoidCallback onTap;
  final VoidCallback onSave;
  final bool showExternalBadge;

  const JobCard({
    super.key,
    required this.job,
    required this.onTap,
    required this.onSave,
    this.showExternalBadge = true,
  });

  @override
  Widget build(BuildContext context) {
    final isBoosted = job.badgeText?.toLowerCase() == 'boosted';
    final hasFooter = job.matchPercent != null ||
        (job.applicantCount != null && job.applicantCount! > 0);

    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.s12),
      child: DecoratedBox(
        decoration: const BoxDecoration(
          borderRadius: AppRadius.lgAll,
          boxShadow: AppShadows.card,
        ),
        child: Material(
          color: AppColors.surface,
          shape: const RoundedRectangleBorder(
            borderRadius: AppRadius.lgAll,
            side: BorderSide(color: AppColors.border),
          ),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: onTap,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(
                  AppSpacing.s16, AppSpacing.s16, AppSpacing.s8, AppSpacing.s16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // ── Logo · title · company · badge · save ──
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      JobCompanyLogo(url: job.companyLogoUrl, name: job.company),
                      const SizedBox(width: AppSpacing.s12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              job.title,
                              style: AppText.subtitle,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                            ),
                            const SizedBox(height: 2),
                            Text(
                              job.company,
                              style: AppText.label,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                            if (job.badgeText != null) ...[
                              const SizedBox(height: AppSpacing.s4),
                              _Badge(
                                label: job.badgeText!,
                                boosted: isBoosted,
                              ),
                            ],
                          ],
                        ),
                      ),
                      SaveIconButton(
                          saved: job.isSaved, onTap: onSave, thing: 'job'),
                    ],
                  ),

                  // ── Fact chips ──
                  const SizedBox(height: AppSpacing.s12),
                  Padding(
                    padding: const EdgeInsets.only(right: AppSpacing.s8),
                    child: Wrap(
                      spacing: AppSpacing.s8,
                      runSpacing: AppSpacing.s8,
                      children: [
                        if (job.workType != null)
                          JobTypeChip.workType(job.workType!),
                        JobTypeChip.jobType(job.jobType),
                        if (job.experienceLevel != null)
                          JobTypeChip.neutral(job.experienceLevel!),
                        if (showExternalBadge && job.isExternalApplication)
                          const ExternalJobChip(),
                      ],
                    ),
                  ),

                  // ── Location · posted ──
                  const SizedBox(height: AppSpacing.s12),
                  Padding(
                    padding: const EdgeInsets.only(right: AppSpacing.s8),
                    child: Row(
                      children: [
                        const Icon(Icons.location_on_outlined,
                            size: 15, color: AppColors.muted),
                        const SizedBox(width: AppSpacing.s4),
                        Expanded(
                          child: Text(
                            job.location,
                            style: AppText.caption,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        const SizedBox(width: AppSpacing.s12),
                        const Icon(Icons.schedule_rounded,
                            size: 14, color: AppColors.muted),
                        const SizedBox(width: AppSpacing.s4),
                        Text(job.postedTimeAgo, style: AppText.caption),
                      ],
                    ),
                  ),

                  // ── Skills ──
                  if (job.skills.isNotEmpty) ...[
                    const SizedBox(height: AppSpacing.s12),
                    SingleChildScrollView(
                      scrollDirection: Axis.horizontal,
                      child: Row(
                        children: job.skills
                            .map((s) => JobSkillChip(label: s))
                            .toList(),
                      ),
                    ),
                  ],

                  // ── Footer: match · applicants ──
                  if (hasFooter) ...[
                    const SizedBox(height: AppSpacing.s12),
                    const Divider(height: 1),
                    const SizedBox(height: AppSpacing.s12),
                    Padding(
                      padding: const EdgeInsets.only(right: AppSpacing.s8),
                      child: Row(
                        children: [
                          if (job.matchPercent != null)
                            JobMatchBadge(percent: job.matchPercent!),
                          const Spacer(),
                          if (job.applicantCount != null &&
                              job.applicantCount! > 0) ...[
                            const Icon(Icons.people_outline_rounded,
                                size: 15, color: AppColors.muted),
                            const SizedBox(width: AppSpacing.s4),
                            Text('${job.applicantCount} applied',
                                style: AppText.caption),
                          ],
                        ],
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Small label under the company name. "Boosted" keeps its gold treatment
/// (the paid premium marker); any other badge is a neutral chip.
class _Badge extends StatelessWidget {
  final String label;
  final bool boosted;

  const _Badge({required this.label, required this.boosted});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.s8, vertical: 2),
      decoration: BoxDecoration(
        color: boosted ? null : AppColors.sunken,
        gradient: boosted
            ? const LinearGradient(colors: [
                AppColors.boostedGold1,
                AppColors.boostedGold2,
                AppColors.boostedGold3,
                AppColors.boostedGold4,
              ])
            : null,
        borderRadius: AppRadius.smAll,
      ),
      child: Text(
        label,
        style: AppText.micro.copyWith(
          color: boosted ? AppColors.boostedText : AppColors.body,
        ),
      ),
    );
  }
}

// ── Company logo ──────────────────────────────────────────────────────────────

/// Company logo tile used on every card and header (design system: logo
/// tile). `surface` + border with the logo contained, so wide wordmarks are
/// never cropped; the first letter on `sunken` when there is no logo.
class JobCompanyLogo extends StatelessWidget {
  final String? url;
  final String name;
  final double size;

  const JobCompanyLogo({
    super.key,
    required this.url,
    required this.name,
    this.size = 48,
  });

  @override
  Widget build(BuildContext context) {
    final radius = size >= 64 ? AppRadius.mdAll : AppRadius.smAll;
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: radius,
        border: Border.all(color: AppColors.border),
      ),
      child: ClipRRect(
        borderRadius: radius,
        child: url != null && url!.isNotEmpty
            ? Padding(
                padding: EdgeInsets.all(size / 12),
                child: Image.network(
                  url!,
                  fit: BoxFit.contain,
                  errorBuilder: (ctx, err, stack) => _initial(),
                ),
              )
            : _initial(),
      ),
    );
  }

  Widget _initial() => ColoredBox(
        color: AppColors.sunken,
        child: Center(
          child: Text(
            name.isNotEmpty ? name[0].toUpperCase() : '?',
            style: (size >= 64 ? AppText.headline : AppText.title)
                .copyWith(color: AppColors.brand950),
          ),
        ),
      );
}

// ── Chips ─────────────────────────────────────────────────────────────────────

/// Neutral fact chip: `sunken` fill, `body` text.
class JobTypeChip extends StatelessWidget {
  final String label;

  const JobTypeChip._({required this.label});

  factory JobTypeChip.workType(String type) => JobTypeChip._(label: type);
  factory JobTypeChip.jobType(String type) => JobTypeChip._(label: type);
  factory JobTypeChip.neutral(String label) => JobTypeChip._(label: label);

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
      decoration: const BoxDecoration(
        color: AppColors.sunken,
        borderRadius: AppRadius.smAll,
      ),
      child: Text(label, style: AppText.label),
    );
  }
}

/// Skill tag: outlined so it reads as secondary to the fact chips.
class JobSkillChip extends StatelessWidget {
  final String label;
  final bool isOverflow;

  const JobSkillChip({super.key, required this.label, this.isOverflow = false});

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(right: AppSpacing.s8),
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: AppRadius.smAll,
        border: Border.all(color: AppColors.border),
      ),
      child: Text(
        label,
        style: AppText.caption.copyWith(
          color: isOverflow ? AppColors.muted : AppColors.body,
          fontWeight: FontWeight.w500,
        ),
      ),
    );
  }
}

/// "External" — the job is applied for on another site.
class ExternalJobChip extends StatelessWidget {
  const ExternalJobChip({super.key});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
      decoration: const BoxDecoration(
        color: AppColors.sunken,
        borderRadius: AppRadius.smAll,
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(Icons.open_in_new_rounded,
              size: 13, color: AppColors.brand700),
          const SizedBox(width: AppSpacing.s4),
          Text('External', style: AppText.label.copyWith(color: AppColors.brand700)),
        ],
      ),
    );
  }
}

/// Match score: strong (85+) brand, fair (65+) warning, else neutral —
/// always with the bolt icon and the number, never colour alone.
class JobMatchBadge extends StatelessWidget {
  final int percent;
  const JobMatchBadge({super.key, required this.percent});

  @override
  Widget build(BuildContext context) {
    final (Color bg, Color fg) = percent >= 85
        ? (AppColors.brand50, AppColors.brand950)
        : percent >= 65
            ? (AppColors.warningSoft, AppColors.warningText)
            : (AppColors.sunken, AppColors.body);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
      decoration: BoxDecoration(color: bg, borderRadius: AppRadius.smAll),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.bolt_rounded, size: 14, color: fg),
          const SizedBox(width: 2),
          Text(
            '$percent% match',
            style: AppText.label.copyWith(color: fg, fontWeight: FontWeight.w600),
          ),
        ],
      ),
    );
  }
}
