import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:nidusjob_mobile/src/const/app_colors.dart';
import 'package:nidusjob_mobile/src/const/app_text.dart';
import 'package:nidusjob_mobile/src/const/app_tokens.dart';
import 'package:nidusjob_mobile/src/features/applications/model/application_detail_model.dart';
import 'package:nidusjob_mobile/src/features/applications/model/application_model.dart';
import 'package:nidusjob_mobile/src/features/applications/provider/applications_provider.dart';
import 'package:nidusjob_mobile/src/features/applications/view/application_tracker_view.dart';
import 'package:nidusjob_mobile/src/features/jobs/repository/job_repository.dart';
import 'package:nidusjob_mobile/src/features/jobs/view/job_detail_view.dart';
import 'package:nidusjob_mobile/src/network/dio_provider.dart';
import 'package:nidusjob_mobile/src/utils/quill_html.dart';
import 'package:nidusjob_mobile/src/utils/snack_utils.dart';
import 'package:nidusjob_mobile/src/widgets/app_blocks.dart';
import 'package:nidusjob_mobile/src/widgets/app_header.dart';
import 'package:nidusjob_mobile/src/widgets/app_states.dart';
import 'package:url_launcher/url_launcher.dart';

// ── Application status (shared by the list, detail and tracker) ─────────────

/// "Interview Scheduled" → "Interview scheduled" (design system: sentence
/// case everywhere).
String applicationStatusText(String status) {
  final label = applicationStatusLabel(status);
  if (label.isEmpty) return label;
  return label[0].toUpperCase() + label.substring(1).toLowerCase();
}

/// Meaning of an application status: progress = brand, a positive outcome =
/// success, a negative one = error, the rest neutral.
AppTone applicationStatusTone(String status) => switch (status) {
      'under_review' ||
      'shortlisted' ||
      'silver_candidate' ||
      'interview_scheduled' =>
        AppTone.brand,
      'accepted' => AppTone.success,
      'rejected' => AppTone.error,
      _ => AppTone.neutral, // submitted, withdrawn, unknown
    };

IconData applicationStatusIcon(String status) => switch (status) {
      'submitted' => Icons.send_rounded,
      'under_review' => Icons.visibility_outlined,
      'shortlisted' || 'silver_candidate' => Icons.star_outline_rounded,
      'interview_scheduled' => Icons.event_rounded,
      'accepted' => Icons.check_circle_rounded,
      'rejected' => Icons.cancel_outlined,
      'withdrawn' => Icons.undo_rounded,
      _ => Icons.info_outline_rounded,
    };

/// Status chip for an application ("Shortlisted", "Rejected"…).
class ApplicationStatusChip extends StatelessWidget {
  final String status;
  const ApplicationStatusChip({super.key, required this.status});

  @override
  Widget build(BuildContext context) => AppStatusChip(
        label: applicationStatusText(status),
        tone: applicationStatusTone(status),
        icon: applicationStatusIcon(status),
      );
}

// ── Screen ───────────────────────────────────────────────────────────────────

class ApplicationDetailView extends ConsumerWidget {
  final String applicationId;

  /// Optional list row — gives the job slug for "View job post".
  final ApplicationModel? application;

  const ApplicationDetailView({
    super.key,
    required this.applicationId,
    this.application,
  });

  static const routePath = '/applications/:id';
  static String pathFor(String id) => '/applications/$id';

  Future<void> _openJob(BuildContext context, WidgetRef ref) async {
    final slug = application?.jobSlug;
    if (slug == null || slug.isEmpty) return;
    final result =
        await JobRepository(dio: ref.read(dioProvider)).getJobDetail(slug);
    if (!context.mounted) return;
    result.fold(
      (f) => context.showErrorSnackBar(f.message),
      (job) => context.push(JobDetailView.routePath, extra: job),
    );
  }

  Future<void> _open(BuildContext context, String url) async {
    final uri = Uri.tryParse(url);
    if (uri == null ||
        !await launchUrl(uri, mode: LaunchMode.externalApplication)) {
      if (context.mounted) context.showErrorSnackBar('Could not open the file');
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final provider = applicationDetailProvider(applicationId);
    final async = ref.watch(provider);

    return Scaffold(
      backgroundColor: AppColors.canvas,
      appBar: const AppHeader(title: 'Application details', showBell: false),
      body: async.when(
        loading: () => const _DetailSkeleton(),
        error: (e, _) => AppErrorState(
          message: "We couldn't load this application. Check your "
              'connection and try again.',
          onRetry: () => ref.invalidate(provider),
        ),
        data: (r) {
          final d = r.detail;
          final coverLetter = d.coverLetter.isEmpty
              ? ''
              : QuillHtml.documentFromSaved(d.coverLetter)
                  .toPlainText()
                  .trim();
          return RefreshIndicator(
            color: AppColors.brand950,
            onRefresh: () => ref.refresh(provider.future),
            child: ListView(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: EdgeInsets.fromLTRB(AppSpacing.s16, AppSpacing.s16,
                  AppSpacing.s16,
                  AppSpacing.s32 + MediaQuery.viewPaddingOf(context).bottom),
              children: [
                AppCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(d.jobTitle, style: AppText.title),
                      const SizedBox(height: 2),
                      Text(d.companyName, style: AppText.label),
                      const SizedBox(height: AppSpacing.s12),
                      Wrap(
                        spacing: AppSpacing.s8,
                        runSpacing: AppSpacing.s8,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: [
                          ApplicationStatusChip(status: d.status),
                          if (d.appliedAt != null)
                            Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                const Icon(Icons.calendar_today_outlined,
                                    size: 14, color: AppColors.muted),
                                const SizedBox(width: AppSpacing.s4),
                                Text(
                                  'Applied ${DateFormat('d MMM y').format(d.appliedAt!)}',
                                  style: AppText.caption,
                                ),
                              ],
                            ),
                        ],
                      ),
                      const SizedBox(height: AppSpacing.s16),
                      Row(
                        children: [
                          Expanded(
                            child: FilledButton.icon(
                              onPressed: () => context.push(
                                  ApplicationTrackerView.pathFor(
                                      applicationId)),
                              icon: const Icon(Icons.radar_rounded, size: 18),
                              label: const FittedBox(
                                fit: BoxFit.scaleDown,
                                child: Text('Live tracker', maxLines: 1),
                              ),
                            ),
                          ),
                          if (application?.jobSlug?.isNotEmpty == true) ...[
                            const SizedBox(width: AppSpacing.s8),
                            Expanded(
                              child: OutlinedButton.icon(
                                onPressed: () => _openJob(context, ref),
                                icon: const Icon(Icons.work_outline_rounded,
                                    size: 18),
                                label: const FittedBox(
                                  fit: BoxFit.scaleDown,
                                  child: Text('View job', maxLines: 1),
                                ),
                              ),
                            ),
                          ],
                        ],
                      ),
                    ],
                  ),
                ),
                if (d.atsMatchScore != null) ...[
                  const SizedBox(height: AppSpacing.s12),
                  _AtsCard(detail: d),
                ],
                const SizedBox(height: AppSpacing.s12),
                _Section(
                  title: 'Resume',
                  child: Material(
                    color: Colors.transparent,
                    child: InkWell(
                      onTap: d.resumeUrl.isEmpty
                          ? null
                          : () => _open(context, d.resumeUrl),
                      borderRadius: AppRadius.smAll,
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                            vertical: AppSpacing.s4),
                        child: Row(
                          children: [
                            const AppIconTile(Icons.description_outlined),
                            const SizedBox(width: AppSpacing.s12),
                            Expanded(
                              child: Text(
                                d.resumeFilename.isNotEmpty
                                    ? d.resumeFilename
                                    : 'Resume',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: AppText.label.copyWith(
                                  color: AppColors.title,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ),
                            if (d.resumeUrl.isNotEmpty)
                              const Icon(Icons.open_in_new_rounded,
                                  size: 18, color: AppColors.muted),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
                if (coverLetter.isNotEmpty) ...[
                  const SizedBox(height: AppSpacing.s12),
                  _Section(
                    title: 'Cover letter',
                    child: Text(coverLetter, style: AppText.body),
                  ),
                ],
                if (r.answers.isNotEmpty) ...[
                  const SizedBox(height: AppSpacing.s12),
                  _Section(
                    title: 'Screening questions',
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        for (final (i, a) in r.answers.indexed) ...[
                          if (i > 0) const Divider(height: AppSpacing.s24),
                          Text(
                            a.question,
                            style: AppText.label.copyWith(
                              color: AppColors.title,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          const SizedBox(height: AppSpacing.s4),
                          Text(a.answer, style: AppText.body),
                        ],
                      ],
                    ),
                  ),
                ],
              ],
            ),
          );
        },
      ),
    );
  }
}

class _AtsCard extends StatelessWidget {
  final ApplicationDetailModel detail;
  const _AtsCard({required this.detail});

  @override
  Widget build(BuildContext context) {
    final score = detail.atsMatchScore!.clamp(0, 100).toDouble();
    // Marks only (the bar); the number stays neutral.
    final color = score >= 70
        ? AppColors.success
        : score >= 40
            ? AppColors.warningText
            : AppColors.error;
    return _Section(
      title: 'ATS match score',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: ClipRRect(
                  borderRadius: AppRadius.fullAll,
                  child: LinearProgressIndicator(
                    value: score / 100,
                    minHeight: 8,
                    color: color,
                    backgroundColor: AppColors.sunken,
                  ),
                ),
              ),
              const SizedBox(width: AppSpacing.s12),
              Text('${score.round()}%', style: AppText.title),
            ],
          ),
          if (detail.matchedKeywords.isNotEmpty)
            _Keywords(
              label: 'Matched keywords',
              words: detail.matchedKeywords,
              tone: AppTone.success,
            ),
          if (detail.missingKeywords.isNotEmpty)
            _Keywords(
              label: 'Missing keywords',
              words: detail.missingKeywords,
              tone: AppTone.error,
            ),
        ],
      ),
    );
  }
}

class _Keywords extends StatelessWidget {
  final String label;
  final List<String> words;
  final AppTone tone;

  const _Keywords({
    required this.label,
    required this.words,
    required this.tone,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: AppSpacing.s16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label,
              style: AppText.caption.copyWith(fontWeight: FontWeight.w600)),
          const SizedBox(height: AppSpacing.s8),
          Wrap(
            spacing: AppSpacing.s8,
            runSpacing: AppSpacing.s8,
            children: [
              for (final w in words) AppStatusChip(label: w, tone: tone),
            ],
          ),
        ],
      ),
    );
  }
}

/// Card with an optional section title.
class _Section extends StatelessWidget {
  final String? title;
  final Widget child;
  const _Section({this.title, required this.child});

  @override
  Widget build(BuildContext context) {
    return AppCard(
      child: SizedBox(
        width: double.infinity,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (title != null) ...[
              Text(title!, style: AppText.title),
              const SizedBox(height: AppSpacing.s12),
            ],
            child,
          ],
        ),
      ),
    );
  }
}

/// Placeholder cards while the application loads.
class _DetailSkeleton extends StatelessWidget {
  const _DetailSkeleton();

  @override
  Widget build(BuildContext context) {
    Widget card(List<Widget> rows) => Padding(
          padding: const EdgeInsets.only(bottom: AppSpacing.s12),
          child: AppCard(
            child: SizedBox(
              width: double.infinity,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: rows,
              ),
            ),
          ),
        );
    return ListView(
      physics: const NeverScrollableScrollPhysics(),
      padding: const EdgeInsets.all(AppSpacing.s16),
      children: [
        card(const [
          SkeletonBox(width: 220, height: 18),
          SizedBox(height: AppSpacing.s8),
          SkeletonBox(width: 140, height: 12),
          SizedBox(height: AppSpacing.s16),
          SkeletonBox(width: 110, height: 22),
          SizedBox(height: AppSpacing.s16),
          SkeletonBox(height: 44, radius: AppRadius.mdAll),
        ]),
        card(const [
          SkeletonBox(width: 120, height: 16),
          SizedBox(height: AppSpacing.s16),
          SkeletonBox(height: 8),
        ]),
        card(const [
          SkeletonBox(width: 80, height: 16),
          SizedBox(height: AppSpacing.s16),
          Row(children: [
            SkeletonBox(width: 40, height: 40),
            SizedBox(width: AppSpacing.s12),
            SkeletonBox(width: 160, height: 14),
          ]),
        ]),
      ],
    );
  }
}
