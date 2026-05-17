import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:nidusjob_mobile/src/const/app_colors.dart';
import 'package:nidusjob_mobile/src/features/jobs/model/job_model.dart';
import 'package:nidusjob_mobile/src/features/jobs/provider/job_provider.dart';
import 'package:nidusjob_mobile/src/features/jobs/view/job_detail_view.dart';

class RecommendedJobsView extends ConsumerWidget {
  static const routePath = '/jobs/recommended';
  const RecommendedJobsView({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final jobsAsync = ref.watch(recommendedJobsProvider);

    return Scaffold(
      backgroundColor: const Color(0xFFF4F6F9),
      body: SafeArea(
        child: Column(
          children: [
            _Header(jobsAsync: jobsAsync),
            Expanded(
              child: jobsAsync.when(
                loading: () => const Center(
                  child: CircularProgressIndicator(color: AppColors.primary),
                ),
                error: (e, _) => Center(
                  child: Text(
                    'Something went wrong',
                    style: TextStyle(color: Colors.grey.shade600),
                  ),
                ),
                data: (jobs) => RefreshIndicator(
                  color: AppColors.primary,
                  onRefresh: () =>
                      ref.refresh(recommendedJobsProvider.future),
                  child: jobs.isEmpty
                      ? const _EmptyState()
                      : ListView.builder(
                          padding:
                              const EdgeInsets.fromLTRB(20, 4, 20, 40),
                          itemCount: jobs.length,
                          itemBuilder: (ctx, i) => _JobCard(
                            job: jobs[i],
                            onTap: () => context.push(
                                JobDetailView.routePath,
                                extra: jobs[i]),
                            onSave: () => ref
                                .read(recommendedJobsProvider.notifier)
                                .toggleSave(jobs[i].id),
                          ),
                        ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ── Header ─────────────────────────────────────────────────────────────────────

class _Header extends StatelessWidget {
  final AsyncValue<List<JobModel>> jobsAsync;
  const _Header({required this.jobsAsync});

  @override
  Widget build(BuildContext context) {
    final count = jobsAsync.asData?.value.length;
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 20, 20, 14),
      child: Row(
        children: [
          GestureDetector(
            onTap: () => context.pop(),
            child: Container(
              width: 38,
              height: 38,
              decoration: BoxDecoration(
                color: Colors.white,
                shape: BoxShape.circle,
                border: Border.all(color: const Color(0xFFE8EDF5)),
              ),
              child: const Icon(
                Icons.arrow_back_ios_new_rounded,
                size: 16,
                color: Color(0xFF1A2B4A),
              ),
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Recommended Jobs',
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w700,
                    color: Color(0xFF1A2B4A),
                    letterSpacing: -0.3,
                  ),
                ),
                if (count != null)
                  Text(
                    '$count jobs matched for you',
                    style: TextStyle(
                      fontSize: 12,
                      color: Colors.grey.shade500,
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

// ── Job Card ───────────────────────────────────────────────────────────────────

class _JobCard extends StatefulWidget {
  final JobModel job;
  final VoidCallback onTap;
  final VoidCallback onSave;

  const _JobCard({
    required this.job,
    required this.onTap,
    required this.onSave,
  });

  @override
  State<_JobCard> createState() => _JobCardState();
}

class _JobCardState extends State<_JobCard> {
  bool _isFollowed = false;

  @override
  Widget build(BuildContext context) {
    final isHot = widget.job.badgeText?.toLowerCase() == 'hot';
    final badgeBg = isHot
        ? const Color(0xFFFFF0F0)
        : const Color(0xFFE8F7EE);
    final badgeFg = isHot
        ? const Color(0xFFD13030)
        : AppColors.primaryDark;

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
            // ── Row 1: Logo + Title + Badge + Follow + Bookmark ──────
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _CompanyLogo(
                    url: widget.job.companyLogoUrl,
                    name: widget.job.company),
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
                          color: Color(0xFF1A2B4A),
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
                        padding: const EdgeInsets.symmetric(
                            horizontal: 8, vertical: 3),
                        decoration: BoxDecoration(
                          color: badgeBg,
                          borderRadius: BorderRadius.circular(20),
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
                    // Follow + Save button pair
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        GestureDetector(
                          onTap: () =>
                              setState(() => _isFollowed = !_isFollowed),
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
                              color: _isFollowed
                                  ? AppColors.primaryDark
                                  : Colors.grey.shade400,
                            ),
                          ),
                        ),
                        const SizedBox(width: 6),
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
                              widget.job.isSaved
                                  ? Icons.bookmark
                                  : Icons.bookmark_border,
                              size: 18,
                              color: widget.job.isSaved
                                  ? AppColors.primaryDark
                                  : Colors.grey.shade400,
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
                if (widget.job.workType != null)
                  _TypeChip.workType(widget.job.workType!),
                _TypeChip.jobType(widget.job.jobType),
                if (widget.job.experienceLevel != null)
                  _TypeChip.neutral(widget.job.experienceLevel!),
              ],
            ),

            // ── Row 3: Location + Posted time ────────────────────────
            const SizedBox(height: 11),
            Row(
              children: [
                Icon(Icons.location_on_outlined,
                    size: 14, color: Colors.grey.shade400),
                const SizedBox(width: 3),
                Expanded(
                  child: Text(
                    widget.job.location,
                    style:
                        TextStyle(fontSize: 12, color: Colors.grey.shade600),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                const SizedBox(width: 12),
                Icon(Icons.access_time_rounded,
                    size: 13, color: Colors.grey.shade400),
                const SizedBox(width: 3),
                Text(
                  widget.job.postedTimeAgo,
                  style:
                      TextStyle(fontSize: 12, color: Colors.grey.shade500),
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
                  children: [
                    ...widget.job.skills.take(4).map(
                          (s) => _SkillChip(label: s),
                        ),
                    if (widget.job.skills.length > 4)
                      _SkillChip(
                        label: '+${widget.job.skills.length - 4}',
                        isOverflow: true,
                      ),
                  ],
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
                  _MatchBadge(percent: widget.job.matchPercent!),
                const Spacer(),
                if (widget.job.applicantCount != null &&
                    widget.job.applicantCount! > 0) ...[
                  Icon(Icons.people_outline_rounded,
                      size: 14, color: Colors.grey.shade400),
                  const SizedBox(width: 4),
                  Text(
                    '${widget.job.applicantCount} applied',
                    style: TextStyle(
                        fontSize: 12, color: Colors.grey.shade500),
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

class _CompanyLogo extends StatelessWidget {
  final String? url;
  final String name;

  const _CompanyLogo({required this.url, required this.name});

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

class _TypeChip extends StatelessWidget {
  final String label;
  final Color bg;
  final Color fg;

  const _TypeChip._({required this.label, required this.bg, required this.fg});

  factory _TypeChip.workType(String type) {
    final (bg, fg) = switch (type) {
      'Remote' => (const Color(0xFFE8F7EE), const Color(0xFF1B6B45)),
      'Hybrid' => (const Color(0xFFEBF2FF), const Color(0xFF1A55A3)),
      _ => (const Color(0xFFF3F4F6), const Color(0xFF4B5563)), // On-site
    };
    return _TypeChip._(label: type, bg: bg, fg: fg);
  }

  factory _TypeChip.jobType(String type) {
    final (bg, fg) = switch (type) {
      'Full-time' => (const Color(0xFFE8F7EE), AppColors.primaryDark),
      'Internship' => (const Color(0xFFFFF3E0), const Color(0xFF8B5000)),
      'Part-time' => (const Color(0xFFFFF3E0), const Color(0xFF8B5000)),
      'Contract' => (const Color(0xFFF3F0FF), const Color(0xFF5B21B6)),
      'Freelance' => (const Color(0xFFF3F0FF), const Color(0xFF5B21B6)),
      _ => (const Color(0xFFF3F4F6), const Color(0xFF4B5563)),
    };
    return _TypeChip._(label: type, bg: bg, fg: fg);
  }

  factory _TypeChip.neutral(String label) => _TypeChip._(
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
        style: TextStyle(
          fontSize: 11,
          fontWeight: FontWeight.w600,
          color: fg,
        ),
      ),
    );
  }
}

// ── Skill Chip ─────────────────────────────────────────────────────────────────

class _SkillChip extends StatelessWidget {
  final String label;
  final bool isOverflow;

  const _SkillChip({required this.label, this.isOverflow = false});

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(right: 6),
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: isOverflow
            ? const Color(0xFFF3F4F6)
            : const Color(0xFFF0F8F4),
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
          color: isOverflow
              ? Colors.grey.shade500
              : AppColors.primaryDark,
        ),
      ),
    );
  }
}

// ── Match Badge ────────────────────────────────────────────────────────────────

class _MatchBadge extends StatelessWidget {
  final int percent;
  const _MatchBadge({required this.percent});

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
      decoration: BoxDecoration(
        color: _bg,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.bolt_rounded, size: 13, color: _fg),
          const SizedBox(width: 3),
          Text(
            '$percent% Match',
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w700,
              color: _fg,
            ),
          ),
        ],
      ),
    );
  }
}

// ── Empty State ────────────────────────────────────────────────────────────────

class _EmptyState extends StatelessWidget {
  const _EmptyState();

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(40),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.work_outline_rounded,
                size: 64, color: Colors.grey.shade300),
            const SizedBox(height: 16),
            Text(
              'No recommendations yet',
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w600,
                color: Colors.grey.shade600,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              'Complete your profile to get personalised job matches.',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 13, color: Colors.grey.shade400),
            ),
          ],
        ),
      ),
    );
  }
}
