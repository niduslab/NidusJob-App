import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:nidusjob_mobile/src/const/app_colors.dart';
import 'package:nidusjob_mobile/src/features/applications/model/application_detail_model.dart';
import 'package:nidusjob_mobile/src/features/applications/model/application_model.dart';
import 'package:nidusjob_mobile/src/features/applications/provider/applications_provider.dart';
import 'package:nidusjob_mobile/src/features/applications/view/application_tracker_view.dart';
import 'package:nidusjob_mobile/src/features/jobs/repository/job_repository.dart';
import 'package:nidusjob_mobile/src/features/jobs/view/job_detail_view.dart';
import 'package:nidusjob_mobile/src/network/dio_provider.dart';
import 'package:nidusjob_mobile/src/utils/quill_html.dart';
import 'package:nidusjob_mobile/src/utils/snack_utils.dart';
import 'package:nidusjob_mobile/src/widgets/app_header.dart';
import 'package:url_launcher/url_launcher.dart';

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
      backgroundColor: const Color(0xFFF8F9FA),
      appBar: const AppHeader(title: 'Application Details', showBell: false),
      body: async.when(
        loading: () => const Center(
          child: CircularProgressIndicator(color: AppColors.primary),
        ),
        error: (e, _) => Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(e.toString(),
                  textAlign: TextAlign.center,
                  style: TextStyle(color: AppColors.grey600)),
              TextButton(
                onPressed: () => ref.invalidate(provider),
                child: const Text('Retry'),
              ),
            ],
          ),
        ),
        data: (r) {
          final d = r.detail;
          final coverLetter = d.coverLetter.isEmpty
              ? ''
              : QuillHtml.documentFromSaved(d.coverLetter)
                  .toPlainText()
                  .trim();
          return RefreshIndicator(
            color: AppColors.primary,
            onRefresh: () => ref.refresh(provider.future),
            child: ListView(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: EdgeInsets.fromLTRB(
                  16, 16, 16, 32 + MediaQuery.viewPaddingOf(context).bottom),
              children: [
                _Card(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Expanded(
                            child: Text(
                              d.jobTitle,
                              style: const TextStyle(
                                fontSize: 17,
                                fontWeight: FontWeight.bold,
                                color: AppColors.black87,
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          _StatusChip(status: d.status),
                        ],
                      ),
                      const SizedBox(height: 4),
                      Text(d.companyName,
                          style: TextStyle(
                              fontSize: 13, color: AppColors.grey600)),
                      if (d.appliedAt != null) ...[
                        const SizedBox(height: 10),
                        Row(
                          children: [
                            Icon(Icons.calendar_today_outlined,
                                size: 14, color: AppColors.grey500),
                            const SizedBox(width: 6),
                            Text(
                              'Applied on ${DateFormat('d MMM y').format(d.appliedAt!)}',
                              style: TextStyle(
                                  fontSize: 12, color: AppColors.grey600),
                            ),
                          ],
                        ),
                      ],
                      const SizedBox(height: 14),
                      Row(
                        children: [
                          Expanded(
                            child: ElevatedButton.icon(
                              onPressed: () => context.push(
                                  ApplicationTrackerView.pathFor(
                                      applicationId)),
                              icon: const Icon(Icons.radar_rounded, size: 18),
                              label: const FittedBox(
                                  fit: BoxFit.scaleDown,
                                  child: Text('Live Tracker', maxLines: 1),
                                ),
                              style: ElevatedButton.styleFrom(
                                backgroundColor: AppColors.primaryDark,
                                foregroundColor: Colors.white,
                                elevation: 0,
                                shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(10)),
                              ),
                            ),
                          ),
                          if (application?.jobSlug?.isNotEmpty == true) ...[
                            const SizedBox(width: 10),
                            Expanded(
                              child: OutlinedButton.icon(
                                onPressed: () => _openJob(context, ref),
                                icon: const Icon(Icons.work_outline_rounded,
                                    size: 18),
                                label: const FittedBox(
                                  fit: BoxFit.scaleDown,
                                  child: Text('View Job', maxLines: 1),
                                ),
                                style: OutlinedButton.styleFrom(
                                  foregroundColor: AppColors.primaryDark,
                                  shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(10)),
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
                  const SizedBox(height: 12),
                  _AtsCard(detail: d),
                ],
                const SizedBox(height: 12),
                _Card(
                  title: 'Resume',
                  child: InkWell(
                    onTap: d.resumeUrl.isEmpty
                        ? null
                        : () => _open(context, d.resumeUrl),
                    borderRadius: BorderRadius.circular(10),
                    child: Row(
                      children: [
                        const Icon(Icons.description_outlined,
                            color: AppColors.primaryDark),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            d.resumeFilename.isNotEmpty
                                ? d.resumeFilename
                                : 'Resume',
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                                fontSize: 14, fontWeight: FontWeight.w600),
                          ),
                        ),
                        if (d.resumeUrl.isNotEmpty)
                          Icon(Icons.open_in_new_rounded,
                              size: 18, color: AppColors.grey500),
                      ],
                    ),
                  ),
                ),
                if (coverLetter.isNotEmpty) ...[
                  const SizedBox(height: 12),
                  _Card(
                    title: 'Cover Letter',
                    child: Text(
                      coverLetter,
                      style: TextStyle(
                          fontSize: 13,
                          height: 1.5,
                          color: AppColors.grey700),
                    ),
                  ),
                ],
                if (r.answers.isNotEmpty) ...[
                  const SizedBox(height: 12),
                  _Card(
                    title: 'Screening Questions',
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        for (final (i, a) in r.answers.indexed) ...[
                          if (i > 0) const Divider(height: 20),
                          Text(
                            a.question,
                            style: const TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w600,
                              color: AppColors.black87,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(a.answer,
                              style: TextStyle(
                                  fontSize: 13, color: AppColors.grey700)),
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
    final color = score >= 70
        ? AppColors.primary
        : score >= 40
            ? const Color(0xFFF59E0B)
            : Colors.red.shade400;
    return _Card(
      title: 'ATS Match Score',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(6),
                  child: LinearProgressIndicator(
                    value: score / 100,
                    minHeight: 8,
                    color: color,
                    backgroundColor: AppColors.grey100,
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Text(
                '${score.round()}%',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w800,
                  color: color,
                ),
              ),
            ],
          ),
          if (detail.matchedKeywords.isNotEmpty)
            _Keywords(
              label: 'Matched keywords',
              words: detail.matchedKeywords,
              fg: AppColors.primaryDark,
              bg: const Color(0xFFDCFCE7),
            ),
          if (detail.missingKeywords.isNotEmpty)
            _Keywords(
              label: 'Missing keywords',
              words: detail.missingKeywords,
              fg: Colors.red.shade700,
              bg: Colors.red.shade50,
            ),
        ],
      ),
    );
  }
}

class _Keywords extends StatelessWidget {
  final String label;
  final List<String> words;
  final Color fg;
  final Color bg;

  const _Keywords({
    required this.label,
    required this.words,
    required this.fg,
    required this.bg,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label,
              style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: AppColors.grey600)),
          const SizedBox(height: 6),
          Wrap(
            spacing: 6,
            runSpacing: 6,
            children: [
              for (final w in words)
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(
                    color: bg,
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(w,
                      style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: fg)),
                ),
            ],
          ),
        ],
      ),
    );
  }
}

class _StatusChip extends StatelessWidget {
  final String status;
  const _StatusChip({required this.status});

  @override
  Widget build(BuildContext context) {
    final (Color fg, Color bg) = switch (status) {
      'rejected' || 'withdrawn' => (Colors.red.shade700, Colors.red.shade50),
      'accepted' ||
      'interview_scheduled' =>
        (AppColors.primaryDark, const Color(0xFFDCFCE7)),
      'shortlisted' ||
      'silver_candidate' =>
        (const Color(0xFFB45309), const Color(0xFFFEF3C7)),
      _ => (const Color(0xFF1D4ED8), const Color(0xFFDBEAFE)),
    };
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration:
          BoxDecoration(color: bg, borderRadius: BorderRadius.circular(20)),
      child: Text(
        applicationStatusLabel(status),
        style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: fg),
      ),
    );
  }
}

class _Card extends StatelessWidget {
  final String? title;
  final Widget child;
  const _Card({this.title, required this.child});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.grey200),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (title != null) ...[
            Text(
              title!.toUpperCase(),
              style: TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w700,
                letterSpacing: 0.8,
                color: AppColors.grey500,
              ),
            ),
            const SizedBox(height: 10),
          ],
          child,
        ],
      ),
    );
  }
}
