import 'package:nidusjob_mobile/src/utils/platform_gate.dart';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:nidusjob_mobile/src/features/assistant/model/autopilot_models.dart';
import 'package:nidusjob_mobile/src/features/assistant/provider/autopilot_provider.dart';
import 'package:nidusjob_mobile/src/features/assistant/view/autopilot_view.dart';
import 'package:nidusjob_mobile/src/features/assistant/view/mock_interview_view.dart';
import 'package:nidusjob_mobile/src/features/assistant/view/autopilot_widgets.dart';
import 'package:nidusjob_mobile/src/const/app_colors.dart';
import 'package:nidusjob_mobile/src/const/app_text.dart';
import 'package:nidusjob_mobile/src/const/app_tokens.dart';
import 'package:nidusjob_mobile/src/features/assistant/model/assistant_format.dart';
import 'package:nidusjob_mobile/src/features/assistant/model/assistant_models.dart';
import 'package:nidusjob_mobile/src/features/assistant/provider/assistant_provider.dart';
import 'package:nidusjob_mobile/src/features/assistant/model/nijo_mood.dart';
import 'package:nidusjob_mobile/src/features/assistant/view/nijo_avatar.dart';
import 'package:nidusjob_mobile/src/features/assistant/view/nijo_widgets.dart';
import 'package:nidusjob_mobile/src/features/verification/provider/verification_provider.dart';
import 'package:nidusjob_mobile/src/features/verification/repository/verification_repository.dart';
import 'package:nidusjob_mobile/src/network/dio_provider.dart';
import 'package:nidusjob_mobile/src/utils/snack_utils.dart';
import 'package:nidusjob_mobile/src/widgets/app_blocks.dart';

part 'assistant_autopilot_cards.dart';
part 'assistant_coach_cards.dart';

/// The cards under one Nijo answer. Unknown card types were already dropped
/// by the parser (a newer backend may send some).
class AssistantCards extends StatelessWidget {
  final AssistantMessage message;
  final List<AssistantMessage> thread;

  /// Sends a chat message (Apply / Save / screening help buttons).
  final ValueChanged<String> onSend;
  final bool sending;

  const AssistantCards({
    super.key,
    required this.message,
    required this.thread,
    required this.onSend,
    required this.sending,
  });

  @override
  Widget build(BuildContext context) {
    final cards = [
      for (final c in message.cards)
        if (c is! AssistantCvAttachmentCard) c,
    ];
    // Only the chat's newest autopilot card is live; one message may carry
    // several (one per change) — only its last counts.
    final lastRule = cards.lastIndexWhere((c) => c is AssistantAutoApplyCard);
    final newestRuleMessage = thread
        .lastWhere((m) => m.cards.any((c) => c is AssistantAutoApplyCard),
            orElse: () => message)
        .id;
    // A newer "turn on autopilot?" card replaces this one.
    final newestProposalMessage = thread
        .lastWhere((m) => m.cards.any((c) => c is AssistantAutopilotConfirmCard),
            orElse: () => message)
        .id;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (final (i, c) in cards.indexed)
          if (c is! AssistantAutoApplyCard || i == lastRule)
          Padding(
            padding: const EdgeInsets.only(top: AppSpacing.s12),
            child: switch (c) {
              AssistantJobsCard() => c.items.isEmpty
                  ? const SizedBox.shrink()
                  : _JobsCard(card: c, onSend: onSend, sending: sending),
              AssistantApplicationsCard() => c.items.isEmpty
                  ? const SizedBox.shrink()
                  : _ApplicationsCard(card: c),
              AssistantApplyResultCard() =>
                _ApplyResultCard(card: c, onSend: onSend, sending: sending),
              AssistantConfirmCard() => _ConfirmCard(
                  card: c,
                  decided: decisionFromThread(thread, c.summary),
                ),
              AssistantLinkCard() => _LinkCard(card: c),
              AssistantInterviewPrepCard() => _InterviewPrepCard(card: c),
              AssistantProfileCompletionCard() =>
                _ProfileCompletionCard(card: c),
              AssistantCvAttachmentCard() => const SizedBox.shrink(),
              AssistantCvListCard() =>
                _CvListCard(card: c, onSend: onSend, sending: sending),
              AssistantCvImprovedCard() =>
                _CvImprovedCard(card: c, onSend: onSend, sending: sending),
              AssistantJobCompareCard() =>
                _JobCompareCard(card: c, onSend: onSend, sending: sending),
              AssistantJobWarningCard() =>
                _JobWarningCard(card: c, onSend: onSend, sending: sending),
              AssistantMemoryCard() => _MemoryCard(card: c),
              AssistantRejectionHelpCard() =>
                _RejectionHelpCard(card: c, onSend: onSend, sending: sending),
              AssistantSalaryCard() => _SalaryCard(card: c),
              AssistantCareerPathCard() =>
                _CareerPathCard(card: c, onSend: onSend, sending: sending),
              AssistantDailyBriefCard() =>
                _DailyBriefCard(card: c, onSend: onSend, sending: sending),
              AssistantVerificationCard() =>
                _VerificationCard(card: c, onSend: onSend, sending: sending),
              AssistantAutoApplyCard() => _AutoApplyCard(
                  card: c, latest: message.id == newestRuleMessage),
              AssistantAutopilotConfirmCard() => _AutopilotConfirmCard(
                  card: c,
                  decided: decisionFromThread(thread, c.proposal.summary),
                  replaced: message.id != newestProposalMessage,
                  onSend: onSend,
                  sending: sending,
                ),
              AssistantScreeningHoldCard() =>
                _ScreeningHoldCard(card: c, onSend: onSend, sending: sending),
            },
          ),
      ],
    );
  }
}

// ── Shared bits ────────────────────────────────────────────────────────────

/// Card heading: small icon tile + title (+ optional trailing text).
class _CardHeader extends StatelessWidget {
  final IconData icon;
  final String title;
  final String? trailing;
  const _CardHeader({required this.icon, required this.title, this.trailing});

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        AppIconTile(icon, size: 32),
        const SizedBox(width: AppSpacing.s12),
        Expanded(
          child: Text(title,
              style: AppText.subtitle, maxLines: 2, overflow: TextOverflow.ellipsis),
        ),
        if (trailing != null)
          Text(trailing!, style: AppText.caption.copyWith(color: AppColors.muted)),
      ],
    );
  }
}

AppTone _matchTone(int match) => match >= 80
    ? AppTone.success
    : match >= 60
        ? AppTone.warning
        : AppTone.neutral;

AppTone _statusTone(String status) {
  final s = status.toLowerCase();
  if (s.contains('reject')) return AppTone.error;
  if (s.contains('withdraw')) return AppTone.neutral;
  if (s.contains('accept') || s.contains('offer') || s.contains('hired')) {
    return AppTone.success;
  }
  return AppTone.brand;
}

/// A text link in `brand700` with a 44px tap height.
class _TextLink extends StatelessWidget {
  final String label;
  final VoidCallback? onTap;
  const _TextLink(this.label, {this.onTap});

  @override
  Widget build(BuildContext context) => TextButton(
        onPressed: onTap,
        style: TextButton.styleFrom(
          foregroundColor: AppColors.brand700,
          minimumSize: const Size(0, 44),
          padding: const EdgeInsets.symmetric(horizontal: AppSpacing.s8),
          textStyle: AppText.label.copyWith(fontWeight: FontWeight.w600),
        ),
        child: Text(label),
      );
}

// ── Jobs ───────────────────────────────────────────────────────────────────

class _JobsCard extends StatefulWidget {
  final AssistantJobsCard card;
  final ValueChanged<String> onSend;
  final bool sending;
  const _JobsCard({required this.card, required this.onSend, required this.sending});

  @override
  State<_JobsCard> createState() => _JobsCardState();
}

class _JobsCardState extends State<_JobsCard> {
  static const _initial = 5;
  bool _all = false;

  // Ticked for "Compare": two or three jobs, like the web.
  final _picked = <int>[];

  void _togglePick(int jobId) => setState(() {
        if (!_picked.remove(jobId) && _picked.length < 3) _picked.add(jobId);
      });

  void _compare() {
    final chosen =
        widget.card.items.where((j) => _picked.contains(j.jobId)).toList();
    widget.onSend('Compare these jobs: '
        '${chosen.map((j) => '"${j.title}" (job id ${j.jobId})').join(' and ')}');
    setState(_picked.clear);
  }

  @override
  Widget build(BuildContext context) {
    final items = widget.card.items;
    final shown = _all ? items : items.take(_initial).toList();
    final canPick = items.length > 1;
    return AppCard(
      padding: const EdgeInsets.fromLTRB(
          AppSpacing.s16, AppSpacing.s16, AppSpacing.s16, AppSpacing.s4),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _CardHeader(
            icon: Icons.work_outline_rounded,
            title: widget.card.title.isEmpty ? 'Jobs' : widget.card.title,
            trailing: '${items.length}',
          ),
          for (final (i, job) in shown.indexed) ...[
            if (i > 0) const Divider(height: 1, color: AppColors.border),
            _JobRow(
              job: job,
              onSend: widget.onSend,
              sending: widget.sending,
              picked: _picked.contains(job.jobId),
              // A full tray (3) only lets you untick.
              onPick: canPick &&
                      (_picked.length < 3 || _picked.contains(job.jobId))
                  ? () => _togglePick(job.jobId)
                  : null,
            ),
          ],
          if (_picked.length >= 2)
            Padding(
              padding: const EdgeInsets.only(top: AppSpacing.s8),
              child: FilledButton.icon(
                onPressed: widget.sending ? null : _compare,
                icon: const Icon(Icons.compare_arrows_rounded, size: 18),
                label: Text('Compare ${_picked.length} jobs'),
              ),
            ),
          if (items.length > _initial)
            Align(
              alignment: Alignment.centerLeft,
              child: _TextLink(
                _all ? 'Show fewer' : 'Show all ${items.length}',
                onTap: () => setState(() => _all = !_all),
              ),
            )
          else
            const SizedBox(height: AppSpacing.s12),
        ],
      ),
    );
  }
}

class _JobRow extends ConsumerWidget {
  final AssistantJobItem job;
  final ValueChanged<String> onSend;
  final bool sending;

  /// Ticked for "Compare"; [onPick] is null when it can't be ticked.
  final bool picked;
  final VoidCallback? onPick;
  const _JobRow({
    required this.job,
    required this.onSend,
    required this.sending,
    this.picked = false,
    this.onPick,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final meta = [
      if (job.company.isNotEmpty) job.company,
      if (job.location != null) job.location!,
      if (job.posted != null) formatDay(job.posted),
    ].join(' · ');
    void open() => openAssistantLink(context, ref, job.url, jobId: job.jobId);
    return Padding(
      padding: const EdgeInsets.only(top: AppSpacing.s12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          InkWell(
            onTap: open,
            borderRadius: AppRadius.smAll,
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(job.title,
                          style: AppText.label.copyWith(
                              color: AppColors.title, fontWeight: FontWeight.w600),
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis),
                      if (meta.isNotEmpty) ...[
                        const SizedBox(height: 2),
                        Text(meta,
                            style: AppText.caption.copyWith(color: AppColors.muted),
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis),
                      ],
                      if (job.risk != null || job.reply != null) ...[
                        const SizedBox(height: AppSpacing.s4),
                        Wrap(
                          spacing: AppSpacing.s4,
                          runSpacing: AppSpacing.s4,
                          children: [
                            if (job.risk != null) _riskChip(job.risk!),
                            if (job.reply != null)
                              AppStatusChip(
                                  label: job.reply!.label,
                                  tone: _replyTone(job.reply!)),
                          ],
                        ),
                      ],
                    ],
                  ),
                ),
                if (job.match != null) ...[
                  const SizedBox(width: AppSpacing.s8),
                  AppStatusChip(
                      label: '${job.match}% match', tone: _matchTone(job.match!)),
                ],
              ],
            ),
          ),
          // Wraps at large text sizes instead of overflowing.
          Wrap(
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              if (job.applied)
                const Padding(
                  padding: EdgeInsets.fromLTRB(0, 12, AppSpacing.s8, 12),
                  child: AppStatusChip(
                      label: 'Applied',
                      tone: AppTone.success,
                      icon: Icons.check_rounded),
                )
              else if (job.external)
                _TextLink('Apply on site', onTap: open)
              else
                _TextLink('Apply',
                    onTap: sending
                        ? null
                        : () => onSend(
                            'Apply to "${job.title}" (job id ${job.jobId})')),
              if (!job.applied)
                _TextLink('Save',
                    onTap: sending
                        ? null
                        : () => onSend(
                            'Save the job "${job.title}" (job id ${job.jobId})')),
              _TextLink('Details', onTap: open),
              if (onPick != null || picked) _CompareTick(picked, onTap: onPick),
            ],
          ),
        ],
      ),
    );
  }
}

/// "Compare" tick on a job row (44px tap height, like the text links).
class _CompareTick extends StatelessWidget {
  final bool picked;
  final VoidCallback? onTap;
  const _CompareTick(this.picked, {this.onTap});

  @override
  Widget build(BuildContext context) {
    final color = picked ? AppColors.brand700 : AppColors.muted;
    return Semantics(
      checked: picked,
      button: true,
      label: 'Compare',
      excludeSemantics: true,
      child: InkWell(
        onTap: onTap,
        borderRadius: AppRadius.smAll,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 44),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: AppSpacing.s8),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  picked
                      ? Icons.check_box_rounded
                      : Icons.check_box_outline_blank_rounded,
                  size: 18,
                  color: color,
                ),
                const SizedBox(width: AppSpacing.s4),
                Text('Compare',
                    style: AppText.label.copyWith(
                        color: color, fontWeight: FontWeight.w600)),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

// ── Applications ───────────────────────────────────────────────────────────

class _ApplicationsCard extends ConsumerWidget {
  final AssistantApplicationsCard card;
  const _ApplicationsCard({required this.card});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _CardHeader(
            icon: Icons.assignment_turned_in_outlined,
            title: card.title.isEmpty ? 'Applications' : card.title,
            trailing: '${card.items.length}',
          ),
          const SizedBox(height: AppSpacing.s4),
          for (final a in card.items)
            InkWell(
              onTap: () => openAssistantLink(context, ref, a.url, jobId: a.jobId),
              borderRadius: AppRadius.smAll,
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: AppSpacing.s8),
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(a.title,
                              style: AppText.label.copyWith(
                                  color: AppColors.title,
                                  fontWeight: FontWeight.w600),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis),
                          Text(
                            [
                              if (a.company.isNotEmpty) a.company,
                              if (a.applied != null) 'Applied ${formatDay(a.applied)}',
                            ].join(' · '),
                            style: AppText.caption.copyWith(color: AppColors.muted),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: AppSpacing.s8),
                    AppStatusChip(
                      label: applicationStatusLabel(a.status),
                      tone: _statusTone(a.status),
                    ),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }
}

// ── Apply result ───────────────────────────────────────────────────────────

class _ApplyResultCard extends ConsumerWidget {
  final AssistantApplyResultCard card;
  final ValueChanged<String> onSend;
  final bool sending;
  const _ApplyResultCard(
      {required this.card, required this.onSend, required this.sending});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final applied = card.applied;
    final skipped = card.skipped;
    final title = applied.isNotEmpty
        ? 'Applications sent'
        : skipped.isNotEmpty
            ? 'Nothing sent this time'
            : 'No new matching jobs';
    final stop = stopReasonLabel(card.stopped);
    void go(String path) => openAssistantLink(context, ref, path);

    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _CardHeader(
            icon: applied.isNotEmpty
                ? Icons.send_rounded
                : Icons.do_not_disturb_on_outlined,
            title: title,
          ),
          if (applied.isNotEmpty || skipped.isNotEmpty) ...[
            const SizedBox(height: AppSpacing.s12),
            Wrap(
              spacing: AppSpacing.s8,
              children: [
                AppStatusChip(
                    label: '${applied.length} applied',
                    tone: applied.isEmpty ? AppTone.neutral : AppTone.success),
                AppStatusChip(label: '${skipped.length} skipped'),
              ],
            ),
          ] else ...[
            const SizedBox(height: AppSpacing.s8),
            Text(
              card.minMatch != null
                  ? 'No new jobs match you at ${card.minMatch}% or more right now.'
                  : 'There was nothing new to apply to.',
              style: AppText.label.copyWith(color: AppColors.body),
            ),
          ],
          for (final a in applied)
            _ResultRow(
              icon: Icons.check_circle_rounded,
              iconColor: AppColors.success,
              title: a.title,
              subtitle: [
                if (a.company.isNotEmpty) a.company,
                if (a.match != null) '${a.match}% match',
              ].join(' · '),
              detail: [
                sentWith(a.cv, a.coverLetter),
                if (a.focus != null) 'matched “${a.focus}”',
              ].where((s) => s.isNotEmpty).join(' · '),
              onTap: () => openAssistantLink(context, ref, a.url, jobId: a.jobId),
            ),
          for (final s in skipped)
            _ResultRow(
              icon: Icons.remove_circle_outline_rounded,
              iconColor: AppColors.muted,
              title: s.title.isNotEmpty
                  ? s.title
                  : (s.jobId != null ? 'Job #${s.jobId}' : 'This job'),
              subtitle: s.company,
              detail: skipReasonLabel(s),
              onTap: s.url.isEmpty && s.jobId == null
                  ? null
                  : () => openAssistantLink(context, ref, s.url, jobId: s.jobId),
              action: switch (s.reason) {
                'screening' => _TextLink(
                    'Help me answer',
                    onTap: sending
                        ? null
                        : () => onSend(
                            'Help me answer the screening questions for '
                            '"${s.title.isEmpty ? 'this job' : s.title}"'
                            '${s.company.isEmpty ? '' : ' at ${s.company}'} and apply'),
                  ),
                'external' when _externalHref(s.detail) != null => _TextLink(
                    'Apply on company site',
                    onTap: () =>
                        openAssistantLink(context, ref, _externalHref(s.detail)),
                  ),
                _ => null,
              },
            ),
          if (stop != null) ...[
            const SizedBox(height: AppSpacing.s12),
            Container(
              padding: const EdgeInsets.fromLTRB(
                  AppSpacing.s12, AppSpacing.s8, AppSpacing.s4, AppSpacing.s8),
              decoration: const BoxDecoration(
                color: AppColors.warningSoft,
                borderRadius: AppRadius.smAll,
              ),
              child: Row(
                children: [
                  Expanded(
                    child: Text(stop,
                        style: AppText.caption.copyWith(color: AppColors.warningText)),
                  ),
                  switch (card.stopped) {
                    'quota' when paymentsEnabled =>
                      _TextLink('See plans', onTap: () => go('/pricing/job-seeker')),
                    'quota' => const SizedBox.shrink(),
                    'profile' => _TextLink('Complete profile',
                        onTap: () => go('/jobseeker/my-profile')),
                    'no_cv' => _TextLink('Upload a CV',
                        onTap: () => go('/jobseeker/resume')),
                    'cover_letter' => _TextLink('Apply without',
                        onTap: sending
                            ? null
                            : () => onSend('Apply to them without cover letters')),
                    _ => const SizedBox.shrink(),
                  },
                ],
              ),
            ),
          ],
          if (applied.isNotEmpty) ...[
            const SizedBox(height: AppSpacing.s8),
            Row(
              children: [
                Expanded(
                  child: Text('You can withdraw any application from Applied jobs.',
                      style: AppText.caption.copyWith(color: AppColors.muted)),
                ),
                _TextLink('Open',
                    onTap: () => go('/jobseeker/applied-jobs')),
              ],
            ),
          ],
        ],
      ),
    );
  }

  /// External skips carry "Apply on the company site: `url or email`".
  /// Only http(s) links and plain e-mail addresses come back out.
  static String? _externalHref(String detail) {
    final url = RegExp(r'''https?://[^\s<>"']+''', caseSensitive: false)
        .firstMatch(detail)
        ?.group(0);
    if (url != null) return url.replaceAll(RegExp(r'[.,;)]+$'), '');
    final email =
        RegExp(r'[\w.+-]+@[\w-]+(\.[\w-]+)+').firstMatch(detail)?.group(0);
    return email == null ? null : 'mailto:$email';
  }
}

class _ResultRow extends StatelessWidget {
  final IconData icon;
  final Color iconColor;
  final String title;
  final String subtitle;
  final String detail;
  final VoidCallback? onTap;
  final Widget? action;

  const _ResultRow({
    required this.icon,
    required this.iconColor,
    required this.title,
    required this.subtitle,
    required this.detail,
    this.onTap,
    this.action,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: AppSpacing.s12),
      child: InkWell(
        onTap: onTap,
        borderRadius: AppRadius.smAll,
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.only(top: 1),
              child: Icon(icon, size: 18, color: iconColor),
            ),
            const SizedBox(width: AppSpacing.s8),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title,
                      style: AppText.label.copyWith(
                          color: AppColors.title, fontWeight: FontWeight.w600),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis),
                  if (subtitle.isNotEmpty)
                    Text(subtitle,
                        style: AppText.caption.copyWith(color: AppColors.body),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis),
                  if (detail.isNotEmpty)
                    Text(detail,
                        style: AppText.caption.copyWith(color: AppColors.muted)),
                  ?action,
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ── Confirm ────────────────────────────────────────────────────────────────

class _ConfirmCard extends ConsumerWidget {
  final AssistantConfirmCard card;

  /// Read from the thread ("Done: …"), so a reload still shows the outcome.
  final AssistantActionStatus? decided;
  const _ConfirmCard({required this.card, this.decided});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final chat = ref.watch(assistantChatProvider);
    final status = chat.decisions[card.actionId] ?? decided;
    final busy = chat.deciding[card.actionId];

    Future<void> decide(bool confirm) async {
      final error = await ref
          .read(assistantChatProvider.notifier)
          .decide(card.actionId, confirm: confirm);
      if (error != null && context.mounted) {
        context.showErrorSnackBar(error);
      }
    }

    final settled = switch (status) {
      'done' => const AppStatusChip(
          label: 'Confirmed — done',
          tone: AppTone.success,
          icon: Icons.check_circle_outline_rounded),
      'cancelled' => const AppStatusChip(
          label: 'Cancelled — nothing changed',
          icon: Icons.block_rounded),
      'failed' => const AppStatusChip(
          label: "Couldn't do it",
          tone: AppTone.error,
          icon: Icons.error_outline_rounded),
      _ => null,
    };

    return Container(
      padding: const EdgeInsets.all(AppSpacing.s16),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: AppRadius.lgAll,
        border: Border.all(
            color: settled == null ? AppColors.brand600 : AppColors.border),
        boxShadow: AppShadows.card,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              const Icon(Icons.verified_user_outlined,
                  size: 16, color: AppColors.brand700),
              const SizedBox(width: AppSpacing.s4),
              Text('NEEDS YOUR OK',
                  style: AppText.micro.copyWith(
                      color: AppColors.brand700, fontWeight: FontWeight.w600)),
            ],
          ),
          const SizedBox(height: AppSpacing.s8),
          Text(card.summary,
              style: AppText.body.copyWith(color: AppColors.title)),
          const SizedBox(height: AppSpacing.s12),
          if (settled != null)
            Align(alignment: Alignment.centerLeft, child: settled)
          else
            Row(
              children: [
                Expanded(
                  child: FilledButton(
                    onPressed: busy != null ? null : () => decide(true),
                    child: busy == true
                        ? const SizedBox(
                            width: 18,
                            height: 18,
                            child: CircularProgressIndicator(
                                strokeWidth: 2, color: AppColors.muted),
                          )
                        : const Text('Confirm'),
                  ),
                ),
                const SizedBox(width: AppSpacing.s8),
                Expanded(
                  child: OutlinedButton(
                    onPressed: busy != null ? null : () => decide(false),
                    child: busy == false
                        ? const SizedBox(
                            width: 18,
                            height: 18,
                            child: CircularProgressIndicator(
                                strokeWidth: 2, color: AppColors.muted),
                          )
                        : const Text('Cancel'),
                  ),
                ),
              ],
            ),
        ],
      ),
    );
  }
}

// ── Link ───────────────────────────────────────────────────────────────────

class _LinkCard extends ConsumerWidget {
  final AssistantLinkCard card;
  const _LinkCard({required this.card});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final target = resolveAssistantLink(card.url);
    if (target == null) return const SizedBox.shrink();
    final external = target is ExternalLinkTarget;
    return AppCard(
      padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.s16, vertical: AppSpacing.s12),
      onTap: () => openAssistantLink(context, ref, card.url),
      child: Row(
        children: [
          AppIconTile(
              external ? Icons.open_in_new_rounded : Icons.arrow_forward_rounded,
              size: 32),
          const SizedBox(width: AppSpacing.s12),
          Expanded(
            child: Text(card.label.isEmpty ? 'Open' : card.label,
                style: AppText.label.copyWith(
                    color: AppColors.title, fontWeight: FontWeight.w600)),
          ),
          const Icon(Icons.chevron_right_rounded, color: AppColors.muted),
        ],
      ),
    );
  }
}

// ── Interview prep (Smart Guide) ───────────────────────────────────────────

class _InterviewPrepCard extends ConsumerWidget {
  final AssistantInterviewPrepCard card;
  const _InterviewPrepCard({required this.card});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _CardHeader(
            icon: Icons.record_voice_over_outlined,
            title: 'Smart Guide',
            trailing:
                '${card.count} question${card.count == 1 ? '' : 's'}',
          ),
          const SizedBox(height: AppSpacing.s8),
          Text(
            [card.title, if (card.company.isNotEmpty) card.company].join(' · '),
            style: AppText.label.copyWith(
                color: AppColors.title, fontWeight: FontWeight.w600),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
          for (final (i, q) in card.preview.indexed)
            Padding(
              padding: const EdgeInsets.only(top: AppSpacing.s8),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    width: 20,
                    height: 20,
                    alignment: Alignment.center,
                    decoration: const BoxDecoration(
                      color: AppColors.sunken,
                      borderRadius: AppRadius.smAll,
                    ),
                    child: Text('${i + 1}',
                        style: AppText.micro.copyWith(
                            color: AppColors.brand950,
                            fontWeight: FontWeight.w600)),
                  ),
                  const SizedBox(width: AppSpacing.s8),
                  Expanded(
                    child: Text(q,
                        style: AppText.label.copyWith(color: AppColors.body)),
                  ),
                ],
              ),
            ),
          Wrap(
            children: [
              _TextLink(
                'Practise with Nijo',
                onTap: () => context.push(
                    MockInterviewView.location(jobId: card.jobId)),
              ),
              _TextLink(
                'All in Applied jobs',
                onTap: () =>
                    openAssistantLink(context, ref, '/jobseeker/applied-jobs'),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

// ── Profile completion ─────────────────────────────────────────────────────

class _ProfileCompletionCard extends ConsumerWidget {
  final AssistantProfileCompletionCard card;
  const _ProfileCompletionCard({required this.card});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final pct = (card.percent ?? 0).clamp(0, 100);
    return AppCard(
      onTap: () => openAssistantLink(context, ref,
          card.url.isEmpty ? '/jobseeker/my-profile' : card.url),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _CardHeader(
            icon: Icons.person_outline_rounded,
            title: 'Profile completion',
            trailing: card.percent == null ? null : '$pct%',
          ),
          const SizedBox(height: AppSpacing.s12),
          ClipRRect(
            borderRadius: AppRadius.fullAll,
            child: LinearProgressIndicator(
              value: pct / 100,
              minHeight: 6,
              backgroundColor: AppColors.sunken,
              color: pct >= 80 ? AppColors.success : AppColors.brand600,
            ),
          ),
          const SizedBox(height: AppSpacing.s8),
          Text('Complete your profile',
              style: AppText.label.copyWith(
                  color: AppColors.brand700, fontWeight: FontWeight.w600)),
        ],
      ),
    );
  }
}
