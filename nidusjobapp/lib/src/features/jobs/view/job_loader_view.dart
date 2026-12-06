import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:nidusjob_mobile/src/const/app_colors.dart';
import 'package:nidusjob_mobile/src/features/jobs/repository/job_repository.dart';
import 'package:nidusjob_mobile/src/features/jobs/view/job_detail_view.dart';
import 'package:nidusjob_mobile/src/features/jobs/view/recommended_jobs_view.dart';
import 'package:nidusjob_mobile/src/network/dio_provider.dart';
import 'package:nidusjob_mobile/src/utils/snack_utils.dart';

/// Opens a job from just its slug or id (a notification knows no more):
/// loads it, then swaps itself for the job detail page. If the job can't be
/// loaded, shows why and opens the recommended jobs instead.
class JobLoaderView extends ConsumerStatefulWidget {
  static const routePath = '/jobs/open/:ref';
  static String pathFor(String ref) => '/jobs/open/${Uri.encodeComponent(ref)}';

  final String jobRef;
  const JobLoaderView({super.key, required this.jobRef});

  @override
  ConsumerState<JobLoaderView> createState() => _JobLoaderViewState();
}

class _JobLoaderViewState extends ConsumerState<JobLoaderView> {
  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final result = await JobRepository(dio: ref.read(dioProvider))
        .getJobDetail(widget.jobRef);
    if (!mounted) return;
    result.fold(
      (f) {
        context.showErrorSnackBar(
          f.code == '404' ? 'This job is no longer available.' : f.message,
        );
        context.pushReplacement(RecommendedJobsView.routePath);
      },
      (job) => context.pushReplacement(JobDetailView.routePath, extra: job),
    );
  }

  @override
  Widget build(BuildContext context) => const Scaffold(
        backgroundColor: AppColors.surface,
        body: Center(child: CircularProgressIndicator()),
      );
}
