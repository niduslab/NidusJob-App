import 'package:flutter/material.dart';
import 'package:nidusjob_mobile/src/const/app_colors.dart';
import 'package:nidusjob_mobile/src/features/jobs/model/job_model.dart';

class JobCard extends StatefulWidget {
  final JobModel job;
  final VoidCallback onTap;
  final VoidCallback onSave;
  final bool showFollow;
  final bool showExternalBadge;

  const JobCard({
    super.key,
    required this.job,
    required this.onTap,
    required this.onSave,
    this.showFollow = true,
    this.showExternalBadge = true,
  });

  @override
  State<JobCard> createState() => _JobCardState();
}

class _JobCardState extends State<JobCard> {
  bool _isFollowed = false;

  @override
  Widget build(BuildContext context) {
    final isBoosted = widget.job.badgeText?.toLowerCase() == 'boosted';
    final badgeBg = isBoosted ? null : const Color(0xFFF3F4F6);
    final badgeFg = isBoosted ? AppColors.boostedText : AppColors.grey600;

    return GestureDetector(
      onTap: widget.onTap,
      child: Container(
        margin: const EdgeInsets.only(bottom: 14),
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: const Color(0xFFEBEFF5)),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.03),
              blurRadius: 8,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // ── Row 1: Logo + Title + Badge + Actions ───────────────
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                JobCompanyLogo(url: widget.job.companyLogoUrl, name: widget.job.company),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        widget.job.title,
                        style: const TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w700,
                          color: AppColors.textDark,
                          height: 1.3,
                        ),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                      const SizedBox(height: 3),
                      Text(
                        widget.job.company,
                        style: const TextStyle(
                          fontSize: 13,
                          color: Color(0xFF6B7280),
                          fontWeight: FontWeight.w500,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    if (widget.job.badgeText != null)
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                        decoration: BoxDecoration(
                          color: badgeBg,
                          gradient: isBoosted
                              ? const LinearGradient(
                                  begin: Alignment.centerLeft,
                                  end: Alignment.centerRight,
                                  colors: [
                                    AppColors.boostedGold1,
                                    AppColors.boostedGold2,
                                    AppColors.boostedGold3,
                                    AppColors.boostedGold4,
                                  ],
                                )
                              : null,
                          borderRadius: BorderRadius.circular(20),
                          border: isBoosted
                              ? Border.all(color: AppColors.boostedGold3)
                              : null,
                          boxShadow: isBoosted
                              ? [
                                  BoxShadow(
                                    color: Colors.black.withValues(alpha: 0.12),
                                    blurRadius: 4,
                                    offset: const Offset(0, 1),
                                  ),
                                ]
                              : null,
                        ),
                        child: Text(
                          widget.job.badgeText!,
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w700,
                            color: badgeFg,
                          ),
                        ),
                      ),
                    const SizedBox(height: 6),
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        if (widget.showFollow) ...[
                          GestureDetector(
                            onTap: () => setState(() => _isFollowed = !_isFollowed),
                            child: Container(
                              padding: const EdgeInsets.all(6),
                              decoration: BoxDecoration(
                                color: _isFollowed
                                    ? const Color(0xFFE8F7EE)
                                    : const Color(0xFFF5F7FA),
                                borderRadius: BorderRadius.circular(8),
                              ),
                              child: Icon(
                                _isFollowed
                                    ? Icons.notifications_rounded
                                    : Icons.notifications_none_rounded,
                                size: 18,
                                color: _isFollowed ? AppColors.primaryDark : AppColors.grey400,
                              ),
                            ),
                          ),
                          const SizedBox(width: 6),
                        ],
                        GestureDetector(
                          onTap: widget.onSave,
                          child: Container(
                            padding: const EdgeInsets.all(6),
                            decoration: BoxDecoration(
                              color: widget.job.isSaved
                                  ? AppColors.accentLight
                                  : const Color(0xFFF5F7FA),
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: Icon(
                              widget.job.isSaved ? Icons.bookmark : Icons.bookmark_border,
                              size: 18,
                              color: widget.job.isSaved ? AppColors.primaryDark : AppColors.grey400,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ],
            ),

            // ── Row 2: Type chips ────────────────────────────────────
            const SizedBox(height: 11),
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: [
                if (widget.job.workType != null) JobTypeChip.workType(widget.job.workType!),
                JobTypeChip.jobType(widget.job.jobType),
                if (widget.job.experienceLevel != null)
                  JobTypeChip.neutral(widget.job.experienceLevel!),
                if (widget.showExternalBadge && widget.job.isExternalApplication)
                  const ExternalJobChip(),
              ],
            ),

            // ── Row 3: Location + Posted time ────────────────────────
            const SizedBox(height: 11),
            Row(
              children: [
                Icon(Icons.location_on_outlined, size: 14, color: AppColors.grey400),
                const SizedBox(width: 3),
                Expanded(
                  child: Text(
                    widget.job.location,
                    style: TextStyle(fontSize: 12, color: AppColors.grey600),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                const SizedBox(width: 12),
                Icon(Icons.access_time_rounded, size: 13, color: AppColors.grey400),
                const SizedBox(width: 3),
                Text(
                  widget.job.postedTimeAgo,
                  style: TextStyle(fontSize: 12, color: AppColors.grey500),
                ),
              ],
            ),

            // ── Row 4: Skills ────────────────────────────────────────
            if (widget.job.skills.isNotEmpty) ...[
              const SizedBox(height: 10),
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                physics: const BouncingScrollPhysics(),
                child: Row(
                  children: widget.job.skills.map((s) => JobSkillChip(label: s)).toList(),
                ),
              ),
            ],

            // ── Row 5: Footer ────────────────────────────────────────
            const SizedBox(height: 12),
            Container(height: 1, color: const Color(0xFFF0F3F8)),
            const SizedBox(height: 10),
            Row(
              children: [
                if (widget.job.matchPercent != null)
                  JobMatchBadge(percent: widget.job.matchPercent!),
                const Spacer(),
                if (widget.job.applicantCount != null && widget.job.applicantCount! > 0) ...[
                  Icon(Icons.people_outline_rounded, size: 14, color: AppColors.grey400),
                  const SizedBox(width: 4),
                  Text(
                    '${widget.job.applicantCount} applied',
                    style: TextStyle(fontSize: 12, color: AppColors.grey500),
                  ),
                ],
              ],
            ),
          ],
        ),
      ),
    );
  }
}

// ── Company Logo ───────────────────────────────────────────────────────────────

class JobCompanyLogo extends StatelessWidget {
  final String? url;
  final String name;

  const JobCompanyLogo({super.key, required this.url, required this.name});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 52,
      height: 52,
      decoration: BoxDecoration(
        color: const Color(0xFFF5F7FA),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: const Color(0xFFE8EDF5)),
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(12),
        child: url != null
            ? Image.network(
                url!,
                fit: BoxFit.cover,
                errorBuilder: (ctx, err, stack) => _initials(),
              )
            : _initials(),
      ),
    );
  }

  Widget _initials() => Center(
        child: Text(
          name.isNotEmpty ? name[0].toUpperCase() : '?',
          style: const TextStyle(
            fontWeight: FontWeight.w700,
            color: AppColors.primary,
            fontSize: 20,
          ),
        ),
      );
}

// ── Type Chip ──────────────────────────────────────────────────────────────────

class JobTypeChip extends StatelessWidget {
  final String label;
  final Color bg;
  final Color fg;

  const JobTypeChip._({required this.label, required this.bg, required this.fg});

  factory JobTypeChip.workType(String type) {
    return JobTypeChip.neutral(type);
  }

  factory JobTypeChip.jobType(String type) {
    return JobTypeChip.neutral(type);
  }

  factory JobTypeChip.neutral(String label) => JobTypeChip._(
        label: label,
        bg: const Color(0xFFF3F4F6),
        fg: const Color(0xFF4B5563),
      );

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        label,
        style: TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: fg),
      ),
    );
  }
}

// ── Skill Chip ─────────────────────────────────────────────────────────────────

class JobSkillChip extends StatelessWidget {
  final String label;
  final bool isOverflow;

  const JobSkillChip({super.key, required this.label, this.isOverflow = false});

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(right: 6),
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: isOverflow ? const Color(0xFFF3F4F6) : const Color(0xFFF0F8F4),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: isOverflow
              ? const Color(0xFFE5E7EB)
              : AppColors.primary.withValues(alpha: 0.2),
        ),
      ),
      child: Text(
        label,
        style: TextStyle(
          fontSize: 11,
          fontWeight: FontWeight.w500,
          color: isOverflow ? AppColors.grey500 : AppColors.primaryDark,
        ),
      ),
    );
  }
}

// ── External Job Chip ──────────────────────────────────────────────────────────

class ExternalJobChip extends StatelessWidget {
  const ExternalJobChip({super.key});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
      decoration: BoxDecoration(
        color: const Color(0xFFF0F4FF),
        borderRadius: BorderRadius.circular(20),
      ),
      child: const Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.open_in_new_rounded, size: 10, color: Color(0xFF3B5BDB)),
          SizedBox(width: 3),
          Text(
            'External',
            style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w600,
              color: Color(0xFF3B5BDB),
            ),
          ),
        ],
      ),
    );
  }
}

// ── Match Badge ────────────────────────────────────────────────────────────────

class JobMatchBadge extends StatelessWidget {
  final int percent;
  const JobMatchBadge({super.key, required this.percent});

  Color get _bg {
    if (percent >= 85) return const Color(0xFFE8F7EE);
    if (percent >= 65) return const Color(0xFFFFF8E8);
    return const Color(0xFFF3F4F6);
  }

  Color get _fg {
    if (percent >= 85) return AppColors.primaryDark;
    if (percent >= 65) return const Color(0xFF92600A);
    return const Color(0xFF4B5563);
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(color: _bg, borderRadius: BorderRadius.circular(20)),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.bolt_rounded, size: 13, color: _fg),
          const SizedBox(width: 3),
          Text(
            '$percent% Match',
            style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: _fg),
          ),
        ],
      ),
    );
  }
}
