import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:nidusjob_mobile/src/const/app_colors.dart';
import 'package:nidusjob_mobile/src/const/app_text.dart';
import 'package:nidusjob_mobile/src/const/app_tokens.dart';
import 'package:nidusjob_mobile/src/features/assistant/provider/assistant_provider.dart';
import 'package:nidusjob_mobile/src/features/assistant/provider/nijo_extras_provider.dart';
import 'package:nidusjob_mobile/src/features/assistant/view/assistant_view.dart';
import 'package:nidusjob_mobile/src/features/assistant/view/nijo_avatar.dart';
import 'package:nidusjob_mobile/src/widgets/app_blocks.dart';

/// Home entry to Nijo (web: dashboard `AssistantDashboardCard`). Hidden while
/// loading, on error, or when NidusJob has Nijo switched off.
class AssistantHomeCard extends ConsumerWidget {
  const AssistantHomeCard({super.key});

  static const _asks = [
    'Find jobs that match me',
    "What's missing from my profile?",
  ];

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final access = ref.watch(assistantAccessProvider).value;
    if (access == null || access.hidden) return const SizedBox.shrink();
    if (!access.allowed && !access.canUpgrade) return const SizedBox.shrink();

    void open([String? ask]) =>
        context.push(AssistantView.location(ask: ask));

    // Today's daily brief, if Nijo sent one (web: dashboard hero tip).
    final brief = access.allowed ? ref.watch(briefProvider).value?.latest : null;
    final todaysBrief =
        brief != null && brief.today && brief.headline.isNotEmpty ? brief : null;

    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.s24),
      child: AppCard(
        onTap: open,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                const NijoAvatar(size: 48),
                const SizedBox(width: AppSpacing.s12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text('Ask Nijo', style: AppText.subtitle),
                      Text(
                        access.allowed
                            ? (access.allowanceLabel ??
                                'Your job search helper')
                            : 'Finds jobs, applies for you, checks your CV',
                        style: AppText.caption.copyWith(color: AppColors.muted),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ],
                  ),
                ),
                const Icon(Icons.chevron_right_rounded, color: AppColors.muted),
              ],
            ),
            const SizedBox(height: AppSpacing.s12),
            if (todaysBrief != null) ...[
              _BriefTip(
                headline: todaysBrief.headline,
                onOpen: () => context.push(AssistantView.location(
                    conversationId: todaysBrief.conversationId)),
              ),
              const SizedBox(height: AppSpacing.s12),
            ],
            if (access.allowed)
              Wrap(
                spacing: AppSpacing.s8,
                runSpacing: AppSpacing.s8,
                children: [
                  for (final ask in _asks)
                    ActionChip(
                      materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                      visualDensity: VisualDensity.compact,
                      label: Text(ask),
                      labelStyle:
                          AppText.caption.copyWith(color: AppColors.brand950),
                      backgroundColor: AppColors.sunken,
                      side: BorderSide.none,
                      shape: const StadiumBorder(),
                      onPressed: () => open(ask),
                    ),
                ],
              )
            else
              Text(
                access.message.isNotEmpty
                    ? access.message
                    : 'Included in every paid plan.',
                style: AppText.label.copyWith(color: AppColors.body),
              ),
          ],
        ),
      ),
    );
  }
}

/// "Your daily brief: 3 new matches and 1 interview" · Open my brief.
class _BriefTip extends StatelessWidget {
  final String headline;
  final VoidCallback onOpen;
  const _BriefTip({required this.headline, required this.onOpen});

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: 'Your daily brief: $headline. Open my brief',
      excludeSemantics: true,
      child: Material(
        color: AppColors.brand50,
        borderRadius: AppRadius.mdAll,
        child: InkWell(
          onTap: onOpen,
          borderRadius: AppRadius.mdAll,
          child: Padding(
            padding: const EdgeInsets.all(AppSpacing.s12),
            child: Row(
              children: [
                const Icon(Icons.wb_sunny_outlined,
                    size: 20, color: AppColors.brand700),
                const SizedBox(width: AppSpacing.s8),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Your daily brief',
                          style: AppText.caption.copyWith(
                              color: AppColors.brand700,
                              fontWeight: FontWeight.w600)),
                      Text(headline,
                          style: AppText.label.copyWith(color: AppColors.title),
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis),
                    ],
                  ),
                ),
                const SizedBox(width: AppSpacing.s8),
                Text('Open',
                    style: AppText.label.copyWith(
                        color: AppColors.brand700,
                        fontWeight: FontWeight.w600)),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
