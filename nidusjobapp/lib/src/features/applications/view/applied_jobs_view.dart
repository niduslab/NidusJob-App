import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:nidusjob_mobile/src/const/app_colors.dart';
import 'package:nidusjob_mobile/src/features/applications/model/application_model.dart';
import 'package:nidusjob_mobile/src/features/applications/provider/applications_provider.dart';
import 'package:nidusjob_mobile/src/features/applications/repository/applications_repository.dart';
import 'package:nidusjob_mobile/src/features/jobs/view/job_detail_view.dart';
import 'package:nidusjob_mobile/src/features/jobs/repository/job_repository.dart';
import 'package:nidusjob_mobile/src/network/dio_provider.dart';

class AppliedJobsView extends ConsumerWidget {
  const AppliedJobsView({super.key});

  static const routePath = '/jobs/applied';

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final pageAsync = ref.watch(applicationsProvider);

    return Scaffold(
      backgroundColor: const Color(0xFFF8F9FA),
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new_rounded,
              size: 20, color: Colors.black87),
          onPressed: () => context.pop(),
        ),
        title: const Text(
          'Applied Jobs',
          style: TextStyle(
              color: Colors.black87,
              fontSize: 18,
              fontWeight: FontWeight.bold),
        ),
      ),
      body: pageAsync.when(
        loading: () =>
            const Center(child: CircularProgressIndicator(color: AppColors.primary)),
        error: (_, _) => Center(
          child: Text('Something went wrong',
              style: TextStyle(color: Colors.grey.shade600)),
        ),
        data: (page) => page.applications.isEmpty
            ? const _EmptyState()
            : RefreshIndicator(
                color: AppColors.primary,
                onRefresh: () =>
                    ref.refresh(applicationsProvider.future),
                child: CustomScrollView(
                  slivers: [
                    SliverToBoxAdapter(
                      child: _MetaBar(meta: page.meta),
                    ),
                    SliverPadding(
                      padding:
                          const EdgeInsets.fromLTRB(16, 12, 16, 40),
                      sliver: SliverList.builder(
                        itemCount: page.applications.length,
                        itemBuilder: (ctx, i) => _AppCard(
                          app: page.applications[i],
                          onTap: () => _openDetail(
                              context, ref, page.applications[i]),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
      ),
    );
  }

  Future<void> _openDetail(
      BuildContext context, WidgetRef ref, ApplicationModel app) async {
    final slug = app.jobSlug;
    if (slug == null || slug.isEmpty) return;

    // Fetch the full job detail to pass as extra to the detail view
    final repo = JobRepository(dio: ref.read(dioProvider));
    final result = await repo.getJobDetail(slug);
    result.fold(
      (_) {},
      (job) {
        if (context.mounted) {
          context.push(JobDetailView.routePath, extra: job);
        }
      },
    );
  }
}

// ── Summary bar ───────────────────────────────────────────────────────────────

class _MetaBar extends StatelessWidget {
  final ApplicationsMeta meta;
  const _MetaBar({required this.meta});

  @override
  Widget build(BuildContext context) {
    return Container(
      color: Colors.white,
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            '${meta.total} application${meta.total == 1 ? '' : 's'} total',
            style: const TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w600,
              color: Colors.black54,
            ),
          ),
          const SizedBox(height: 12),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                if (meta.submitted > 0)
                  _StatChip(
                      label: 'Submitted',
                      count: meta.submitted,
                      color: const Color(0xFF4CAF50)),
                if (meta.underReview > 0)
                  _StatChip(
                      label: 'In Review',
                      count: meta.underReview,
                      color: const Color(0xFFFF9800)),
                if (meta.shortlisted > 0)
                  _StatChip(
                      label: 'Shortlisted',
                      count: meta.shortlisted,
                      color: const Color(0xFF2196F3)),
                if (meta.accepted > 0)
                  _StatChip(
                      label: 'Accepted',
                      count: meta.accepted,
                      color: const Color(0xFF43A047)),
                if (meta.rejected > 0)
                  _StatChip(
                      label: 'Rejected',
                      count: meta.rejected,
                      color: const Color(0xFFF44336)),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _StatChip extends StatelessWidget {
  final String label;
  final int count;
  final Color color;

  const _StatChip({
    required this.label,
    required this.count,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(right: 8),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: color.withValues(alpha: 0.3)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 7,
            height: 7,
            decoration: BoxDecoration(color: color, shape: BoxShape.circle),
          ),
          const SizedBox(width: 6),
          Text(
            '$label $count',
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: color,
            ),
          ),
        ],
      ),
    );
  }
}

// ── Application card ──────────────────────────────────────────────────────────

class _AppCard extends StatelessWidget {
  final ApplicationModel app;
  final VoidCallback onTap;

  const _AppCard({required this.app, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final statusColor = _statusColor(app.status);

    return GestureDetector(
      onTap: onTap,
      child: Container(
        margin: const EdgeInsets.only(bottom: 12),
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: Colors.grey.shade200, width: 1.5),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            _CompanyLogo(url: app.companyLogoUrl, name: app.companyName),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    app.companyName.toUpperCase(),
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                      letterSpacing: 1.2,
                      color: Colors.blueGrey.shade400,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    app.jobTitle,
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                      color: Color(0xFF0A1F24),
                    ),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      _StatusChip(
                          label: app.statusLabel,
                          color: statusColor),
                      const SizedBox(width: 8),
                      Text(
                        app.appliedTimeAgo,
                        style: TextStyle(
                          fontSize: 11,
                          color: Colors.grey.shade500,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            Icon(Icons.chevron_right,
                color: Colors.grey.shade400, size: 24),
          ],
        ),
      ),
    );
  }

  static Color _statusColor(String status) => switch (status) {
        'submitted' => const Color(0xFF4CAF50),
        'under_review' => const Color(0xFFFF9800),
        'shortlisted' || 'silver_candidate' => const Color(0xFF2196F3),
        'accepted' => const Color(0xFF43A047),
        'rejected' => const Color(0xFFF44336),
        _ => Colors.grey,
      };
}

class _StatusChip extends StatelessWidget {
  final String label;
  final Color color;

  const _StatusChip({required this.label, required this.color});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: Colors.grey.shade100,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.circle, size: 8, color: color),
          const SizedBox(width: 6),
          Text(
            label,
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: Colors.blueGrey.shade700,
            ),
          ),
        ],
      ),
    );
  }
}

class _CompanyLogo extends StatelessWidget {
  final String? url;
  final String name;

  const _CompanyLogo({required this.url, required this.name});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 50,
      height: 50,
      decoration: BoxDecoration(
        color: Colors.grey.shade100,
        borderRadius: BorderRadius.circular(12),
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(12),
        child: url != null
            ? Image.network(
                url!,
                fit: BoxFit.cover,
                errorBuilder: (_, _, _) => _fallback(),
              )
            : _fallback(),
      ),
    );
  }

  Widget _fallback() => Center(
        child: Text(
          name.isNotEmpty ? name[0].toUpperCase() : '?',
          style: const TextStyle(
            fontSize: 20,
            fontWeight: FontWeight.bold,
            color: AppColors.primaryDark,
          ),
        ),
      );
}

// ── Empty state ───────────────────────────────────────────────────────────────

class _EmptyState extends StatelessWidget {
  const _EmptyState();

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.assignment_outlined,
              size: 72, color: Colors.grey.shade200),
          const SizedBox(height: 16),
          Text(
            'No applications yet',
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.bold,
              color: Colors.grey.shade400,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'Jobs you apply to will appear here',
            style: TextStyle(fontSize: 14, color: Colors.grey.shade400),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }
}
