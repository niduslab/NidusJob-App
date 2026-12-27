import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:nidusjob_mobile/src/const/app_colors.dart';
import 'package:nidusjob_mobile/src/const/app_text.dart';
import 'package:nidusjob_mobile/src/const/app_tokens.dart';
import 'package:nidusjob_mobile/src/features/assistant/model/assistant_format.dart';
import 'package:nidusjob_mobile/src/features/jobs/repository/job_repository.dart';
import 'package:nidusjob_mobile/src/features/jobs/view/job_detail_view.dart';
import 'package:nidusjob_mobile/src/network/dio_provider.dart';
import 'package:nidusjob_mobile/src/utils/platform_gate.dart';
import 'package:nidusjob_mobile/src/utils/snack_utils.dart';
import 'package:url_launcher/url_launcher.dart';

/// "BETA" pill next to Nijo's name (same as the web).
class NijoBetaBadge extends StatelessWidget {
  const NijoBetaBadge({super.key});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1),
      decoration: const BoxDecoration(
        color: AppColors.mint200,
        borderRadius: AppRadius.fullAll,
      ),
      child: Text(
        'BETA',
        style: AppText.micro.copyWith(
          color: AppColors.brand950,
          fontWeight: FontWeight.w700,
          letterSpacing: 0.6,
          height: 1.4,
        ),
      ),
    );
  }
}

/// Opens a link from a Nijo card: a job (loaded by slug / id), an app screen,
/// or the browser for everything else.
Future<void> openAssistantLink(
  BuildContext context,
  WidgetRef ref,
  String? url, {
  int? jobId,
}) async {
  // iOS: never open pricing / checkout pages from Nijo's cards or replies.
  if (!paymentsEnabled &&
      url != null &&
      RegExp(r'/(pricing|plans|checkout|billing|subscription|offer)\b',
              caseSensitive: false)
          .hasMatch(url)) {
    return;
  }
  final target = resolveAssistantLink(url, jobId: jobId);
  switch (target) {
    case null:
      return;
    case JobLinkTarget(:final slugOrId):
      final result = await JobRepository(dio: ref.read(dioProvider))
          .getJobDetail(slugOrId);
      if (!context.mounted) return;
      result.fold(
        (f) => context.showErrorSnackBar(f.message),
        (job) => context.push(JobDetailView.routePath, extra: job),
      );
    case RouteLinkTarget(:final path):
      context.push(path);
    case ExternalLinkTarget(:final uri):
      final ok = await launchUrl(uri, mode: LaunchMode.externalApplication);
      if (!ok && context.mounted) {
        context.showErrorSnackBar("Couldn't open the link.");
      }
  }
}

/// Nijo's reply text: paragraphs, bullets, headings, **bold** / _italic_ and
/// tables (scroll sideways when wide).
class AssistantRichText extends StatelessWidget {
  final String content;
  final Color color;
  const AssistantRichText(
    this.content, {
    super.key,
    this.color = AppColors.title,
  });

  @override
  Widget build(BuildContext context) {
    final blocks = parseAssistantText(content);
    final base = AppText.body.copyWith(color: color, height: 1.55);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        for (final (i, b) in blocks.indexed) ...[
          if (i > 0) const SizedBox(height: AppSpacing.s8),
          _block(b, base),
        ],
      ],
    );
  }

  Widget _block(TextBlock b, TextStyle base) => switch (b) {
        ParagraphBlock(:final lines) => Text.rich(
            TextSpan(children: [
              for (final (i, l) in lines.indexed) ...[
                if (i > 0) const TextSpan(text: '\n'),
                ..._spans(l),
              ],
            ]),
            style: base,
          ),
        HeadingBlock(:final text) => Padding(
            padding: const EdgeInsets.only(top: AppSpacing.s4),
            child: Text.rich(
              TextSpan(children: _spans(text)),
              style: AppText.subtitle.copyWith(color: color),
            ),
          ),
        ListBlock(:final items) => Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              for (final item in items)
                Padding(
                  padding: const EdgeInsets.only(bottom: AppSpacing.s4),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Padding(
                        padding: const EdgeInsets.fromLTRB(2, 9, 10, 0),
                        child: Container(
                          width: 5,
                          height: 5,
                          decoration: const BoxDecoration(
                            color: AppColors.brand600,
                            shape: BoxShape.circle,
                          ),
                        ),
                      ),
                      Expanded(
                        child: Text.rich(TextSpan(children: _spans(item)),
                            style: base),
                      ),
                    ],
                  ),
                ),
            ],
          ),
        TableBlock() => _table(b, base),
      };

  Widget _table(TableBlock t, TextStyle base) {
    final cell = AppText.label.copyWith(color: color, height: 1.4);
    TableRow row(List<TextLine> cells, {bool header = false}) => TableRow(
          decoration: header
              ? const BoxDecoration(color: AppColors.sunken)
              : null,
          children: [
            for (final c in cells)
              Padding(
                padding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.s12, vertical: AppSpacing.s8),
                child: Text.rich(
                  TextSpan(children: _spans(c)),
                  style: header
                      ? cell.copyWith(fontWeight: FontWeight.w600)
                      : cell,
                ),
              ),
          ],
        );
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 560),
        child: Table(
          defaultColumnWidth: const IntrinsicColumnWidth(),
          border: TableBorder.all(
            color: AppColors.border,
            borderRadius: AppRadius.smAll,
          ),
          children: [
            if (t.header != null) row(t.header!, header: true),
            for (final r in t.rows) row(r),
          ],
        ),
      ),
    );
  }

  static List<InlineSpan> _spans(TextLine line) => [
        for (final s in line)
          TextSpan(
            text: s.text,
            style: s.code
                ? const TextStyle(
                    color: AppColors.brand700,
                    backgroundColor: AppColors.sunken,
                    fontWeight: FontWeight.w500,
                  )
                : s.bold
                    ? const TextStyle(fontWeight: FontWeight.w600)
                    : s.italic
                        ? const TextStyle(fontStyle: FontStyle.italic)
                        : null,
          ),
      ];
}
