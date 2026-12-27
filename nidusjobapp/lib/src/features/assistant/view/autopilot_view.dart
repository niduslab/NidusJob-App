import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:nidusjob_mobile/src/const/app_colors.dart';
import 'package:nidusjob_mobile/src/const/app_text.dart';
import 'package:nidusjob_mobile/src/const/app_tokens.dart';
import 'package:nidusjob_mobile/src/features/assistant/model/autopilot_models.dart';
import 'package:nidusjob_mobile/src/features/assistant/provider/autopilot_provider.dart';
import 'package:nidusjob_mobile/src/features/assistant/view/assistant_activity_view.dart';
import 'package:nidusjob_mobile/src/features/assistant/view/assistant_cards.dart';
import 'package:nidusjob_mobile/src/features/assistant/view/assistant_view.dart';
import 'package:nidusjob_mobile/src/features/assistant/view/autopilot_week.dart';
import 'package:nidusjob_mobile/src/features/assistant/view/autopilot_widgets.dart';
import 'package:nidusjob_mobile/src/features/assistant/view/nijo_widgets.dart';
import 'package:nidusjob_mobile/src/features/subscription/view/plans_view.dart';
import 'package:nidusjob_mobile/src/utils/platform_gate.dart';
import 'package:nidusjob_mobile/src/widgets/app_blocks.dart';
import 'package:nidusjob_mobile/src/widgets/app_header.dart';
import 'package:nidusjob_mobile/src/widgets/app_states.dart';

/// Autopilot: the live rule (change it, pause, stop), jobs waiting for
/// screening answers, and what it did lately (web: header popover +
/// Activity's autopilot panel).
class AutopilotView extends ConsumerStatefulWidget {
  static const routePath = '/assistant/autopilot';
  const AutopilotView({super.key});

  @override
  ConsumerState<AutopilotView> createState() => _AutopilotViewState();
}

class _AutopilotViewState extends ConsumerState<AutopilotView> {
  int? _open;

  @override
  void initState() {
    super.initState();
    // Fresh numbers every time the screen opens.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      ref.read(autoApplyProvider.notifier).reload();
      ref.invalidate(heldJobsProvider);
    });
  }

  Future<void> _refresh() async {
    ref.invalidate(heldJobsProvider);
    await ref.read(autoApplyProvider.notifier).reload();
  }

  @override
  Widget build(BuildContext context) {
    final rule = ref.watch(autoApplyProvider);
    final held = ref.watch(heldJobsProvider).value;
    return Scaffold(
      backgroundColor: AppColors.canvas,
      appBar: AppHeader(
        title: 'Autopilot',
        showBell: false,
        actions: [
          IconButton(
            tooltip: "Nijo's activity",
            onPressed: () => context.push(AssistantActivityView.routePath),
            icon: const Icon(Icons.list_alt_rounded, color: AppColors.title),
          ),
        ],
      ),
      body: switch (rule) {
        AsyncValue(:final value?) => RefreshIndicator(
            onRefresh: _refresh,
            child: ListView(
              padding: const EdgeInsets.fromLTRB(
                  AppSpacing.s16, AppSpacing.s16, AppSpacing.s16, AppSpacing.s32),
              children: [
                AppCard(child: AutopilotSummary(state: value, live: true)),
                if (value.week.isNotEmpty) ...[
                  const SizedBox(height: AppSpacing.s16),
                  AppCard(child: AutopilotWeek(week: value.week)),
                ],
                if (held != null && held.items.isNotEmpty) ...[
                  const SizedBox(height: AppSpacing.s24),
                  Text('Waiting for your answers', style: AppText.title),
                  const SizedBox(height: AppSpacing.s4),
                  Text(
                    "These match you, but employers ask questions only you can "
                    "answer. Answer and I'll apply right away.",
                    style: AppText.label.copyWith(color: AppColors.body),
                  ),
                  for (final item in held.items)
                    HeldJobForm(
                      key: ValueKey(item.holdId),
                      item: item,
                      pending: true,
                      open: (_open ?? held.items.first.holdId) == item.holdId,
                      onToggle: () => setState(() => _open =
                          (_open ?? held.items.first.holdId) == item.holdId
                              ? -1
                              : item.holdId),
                      onSend: (text) =>
                          context.push(AssistantView.location(ask: text)),
                    ),
                ],
                if (value.recent.isNotEmpty) ...[
                  const SizedBox(height: AppSpacing.s24),
                  Text('Lately', style: AppText.title),
                  const SizedBox(height: AppSpacing.s8),
                  AppCard(
                    padding: EdgeInsets.zero,
                    child: Column(
                      children: [
                        for (final (i, d) in value.recent.indexed) ...[
                          if (i > 0)
                            const Divider(height: 1, color: AppColors.border),
                          _DecisionRow(decision: d),
                        ],
                      ],
                    ),
                  ),
                ],
                const SizedBox(height: AppSpacing.s16),
                AppCard(
                  onTap: () => context.push(AssistantActivityView.routePath),
                  child: Row(
                    children: [
                      const AppIconTile(Icons.list_alt_rounded, size: 32),
                      const SizedBox(width: AppSpacing.s12),
                      Expanded(
                        child: Text("Everything Nijo did for you",
                            style: AppText.label.copyWith(
                                color: AppColors.title,
                                fontWeight: FontWeight.w600)),
                      ),
                      const Icon(Icons.chevron_right_rounded,
                          color: AppColors.muted),
                    ],
                  ),
                ),
              ],
            ),
          ),
        AsyncValue(:final error?) when !rule.isLoading => _Unavailable(
            message: '$error',
            onRetry: () => ref.invalidate(autoApplyProvider),
          ),
        _ => const Center(child: CircularProgressIndicator()),
      },
    );
  }
}

/// Autopilot isn't in the plan (403) or failed to load.
class _Unavailable extends StatelessWidget {
  final String message;
  final VoidCallback onRetry;
  const _Unavailable({required this.message, required this.onRetry});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(AppSpacing.s16),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          AppErrorState(message: message, onRetry: onRetry),
          if (paymentsEnabled) ...[
            const SizedBox(height: AppSpacing.s8),
            OutlinedButton(
              onPressed: () => context.push(PlansView.routePath),
              child: const Text('See plans'),
            ),
          ],
        ],
      ),
    );
  }
}

/// One thing autopilot did with a job (applied / skipped / failed).
class _DecisionRow extends ConsumerWidget {
  final AutoApplyDecision decision;
  const _DecisionRow({required this.decision});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final d = decision;
    final (label, tone) = switch (d.status) {
      'applied' => ('Applied', AppTone.success),
      'failed' => ('Failed', AppTone.error),
      _ => ('Skipped', AppTone.neutral),
    };
    final reason = decisionReason(d);
    return InkWell(
      onTap: () => openAssistantLink(context, ref, d.url, jobId: d.jobId),
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.s12),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(d.title.isEmpty ? 'A job' : d.title,
                      style: AppText.label.copyWith(
                          color: AppColors.title, fontWeight: FontWeight.w600),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis),
                  Text(
                    [
                      if (d.company.isNotEmpty) d.company,
                      if (d.match != null) '${d.match}% match',
                      d.source == 'rule' ? 'Autopilot' : 'Chat',
                      if (d.at != null) whenLabel(d.at!),
                    ].join(' · '),
                    style: AppText.caption.copyWith(color: AppColors.muted),
                  ),
                  if (d.status != 'applied' && reason.isNotEmpty)
                    Text(reason,
                        style: AppText.caption.copyWith(color: AppColors.body)),
                ],
              ),
            ),
            const SizedBox(width: AppSpacing.s8),
            AppStatusChip(label: label, tone: tone),
          ],
        ),
      ),
    );
  }
}
