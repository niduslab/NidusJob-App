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
      backgroundColor: const Color(0xFFF8F9FA),
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 24, 24, 16),
              child: Row(
                children: [
                  GestureDetector(
                    onTap: () => context.pop(),
                    child: const Icon(Icons.arrow_back,
                        size: 24, color: Colors.black87),
                  ),
                  const SizedBox(width: 16),
                  const Expanded(
                    child: Text('Recommended Jobs',
                        style: TextStyle(
                            color: Colors.black87,
                            fontSize: 20,
                            fontWeight: FontWeight.bold)),
                  ),
                  Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      shape: BoxShape.circle,
                      border: Border.all(color: Colors.grey.shade300),
                    ),
                    child:
                        const Icon(Icons.tune, size: 20, color: Colors.black87),
                  ),
                ],
              ),
            ),
            Expanded(
              child: jobsAsync.when(
                loading: () =>
                    const Center(child: CircularProgressIndicator()),
                error: (e, _) =>
                    Center(child: Text('Something went wrong: $e')),
                data: (jobs) => RefreshIndicator(
                  onRefresh: () => ref.refresh(recommendedJobsProvider.future),
                  child: ListView.builder(
                    padding: const EdgeInsets.fromLTRB(24, 8, 24, 32),
                    itemCount: jobs.length,
                    itemBuilder: (ctx, i) => GestureDetector(
                      onTap: () =>
                          context.push(JobDetailView.routePath, extra: jobs[i]),
                      child: _VerticalJobCard(job: jobs[i], ref: ref),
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

// ── Vertical job card ─────────────────────────────────────────────────────────

class _VerticalJobCard extends StatelessWidget {
  final JobModel job;
  final WidgetRef ref;

  const _VerticalJobCard({required this.job, required this.ref});

  @override
  Widget build(BuildContext context) {
    final isHot = job.badgeText?.toLowerCase() == 'hot';
    final badgeBg = isHot
        ? Colors.red.shade50
        : AppColors.background.withValues(alpha: 0.7);
    final badgeFg = isHot ? Colors.red.shade700 : AppColors.primaryDark;

    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.grey.shade200, width: 1.5),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Company logo
              Container(
                width: 52,
                height: 52,
                decoration: BoxDecoration(
                  color: Colors.grey.shade100,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(12),
                  child: job.companyLogoUrl != null
                      ? Image.network(
                          job.companyLogoUrl!,
                          fit: BoxFit.cover,
                          errorBuilder: (_, _, _) =>
                              _fallback(job.company),
                        )
                      : _fallback(job.company),
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(job.title,
                        style: const TextStyle(
                            color: Colors.black87,
                            fontSize: 16,
                            fontWeight: FontWeight.bold)),
                    const SizedBox(height: 4),
                    Text(job.company,
                        style: TextStyle(
                            color: Colors.grey.shade500, fontSize: 14)),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  if (job.badgeText != null)
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 10, vertical: 4),
                      decoration: BoxDecoration(
                        color: badgeBg,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Text(job.badgeText!,
                          style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w700,
                              color: badgeFg)),
                    ),
                  const SizedBox(height: 4),
                  GestureDetector(
                    onTap: () => ref
                        .read(recommendedJobsProvider.notifier)
                        .toggleSave(job.id),
                    child: Container(
                      padding: const EdgeInsets.all(6),
                      decoration: BoxDecoration(
                        color: job.isSaved
                            ? AppColors.background
                            : Colors.grey.shade100,
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Icon(
                        job.isSaved
                            ? Icons.bookmark
                            : Icons.bookmark_border,
                        color: job.isSaved
                            ? AppColors.primaryDark
                            : Colors.grey.shade500,
                        size: 18,
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 12),
            child: Divider(
                color: Colors.grey.shade100, height: 1, thickness: 1.5),
          ),
          Row(
            children: [
              Icon(Icons.location_on, size: 16, color: Colors.grey.shade500),
              const SizedBox(width: 4),
              Expanded(
                child: Text(job.location,
                    style: TextStyle(
                        color: Colors.grey.shade600,
                        fontSize: 13,
                        fontWeight: FontWeight.w500),
                    overflow: TextOverflow.ellipsis),
              ),
              const SizedBox(width: 12),
              Icon(Icons.payments_rounded,
                  size: 16,
                  color: AppColors.primary.withValues(alpha: 0.8)),
              const SizedBox(width: 4),
              Expanded(
                child: Text(job.salaryDisplay,
                    style: const TextStyle(
                        color: Colors.black87,
                        fontSize: 13,
                        fontWeight: FontWeight.w600),
                    overflow: TextOverflow.ellipsis),
              ),
              const SizedBox(width: 12),
              if (job.matchPercent != null)
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                  decoration: BoxDecoration(
                    color: AppColors.primary.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text('${job.matchPercent}% match',
                      style: const TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                          color: AppColors.primary)),
                ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _fallback(String company) => Center(
        child: Text(
            company.isNotEmpty ? company[0].toUpperCase() : '?',
            style: const TextStyle(
                fontWeight: FontWeight.bold, color: AppColors.primaryDark)),
      );
}
