import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:nidusjob_mobile/src/const/app_colors.dart';
import 'package:nidusjob_mobile/src/const/app_text.dart';
import 'package:nidusjob_mobile/src/const/app_tokens.dart';
import 'package:nidusjob_mobile/src/features/support/model/support_ticket_model.dart';
import 'package:nidusjob_mobile/src/features/support/provider/support_provider.dart';
import 'package:nidusjob_mobile/src/features/support/view/support_widgets.dart';
import 'package:nidusjob_mobile/src/utils/snack_utils.dart';
import 'package:nidusjob_mobile/src/widgets/app_blocks.dart';
import 'package:nidusjob_mobile/src/widgets/app_header.dart';
import 'package:nidusjob_mobile/src/widgets/app_states.dart';

class SupportTicketView extends ConsumerWidget {
  final int ticketId;

  const SupportTicketView({super.key, required this.ticketId});

  static const routePath = '/support/:id';
  static String pathFor(int id) => '/support/$id';

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final provider = supportTicketDetailProvider(ticketId);
    final async = ref.watch(provider);
    final title = async.asData?.value.ref ?? 'Ticket';

    return Scaffold(
      backgroundColor: AppColors.canvas,
      appBar: AppHeader(title: title, showBell: false),
      body: async.when(
        loading: () => const _ThreadSkeleton(),
        error: (e, _) => AppErrorState(
          message: e.toString(),
          onRetry: () => ref.invalidate(provider),
        ),
        data: (ticket) => Column(
          children: [
            Expanded(
              child: RefreshIndicator(
                color: AppColors.brand950,
                onRefresh: () => ref.refresh(provider.future),
                child: ListView(
                  physics: const AlwaysScrollableScrollPhysics(),
                  padding: const EdgeInsets.fromLTRB(AppSpacing.s16,
                      AppSpacing.s12, AppSpacing.s16, AppSpacing.s16),
                  children: [
                    _Header(ticket: ticket),
                    const SizedBox(height: AppSpacing.s16),
                    // The ticket description is the first message.
                    _MessageBubble(
                      authorName: ticket.user.name,
                      isAdmin: false,
                      body: ticket.description,
                      attachments: ticket.attachments,
                      createdAt: ticket.createdAt,
                    ),
                    for (final r in ticket.replies)
                      _MessageBubble(
                        authorName: r.author.name,
                        isAdmin: r.isAdmin,
                        body: r.body,
                        attachments: r.attachments,
                        createdAt: r.createdAt,
                      ),
                  ],
                ),
              ),
            ),
            if (ticket.isClosed)
              const _ClosedBanner()
            else ...[
              if (ticket.isResolved) _ResolvedBanner(ticketId: ticketId),
              _ReplyComposer(ticketId: ticketId),
            ],
          ],
        ),
      ),
    );
  }
}

class _Header extends StatelessWidget {
  final SupportTicketModel ticket;
  const _Header({required this.ticket});

  @override
  Widget build(BuildContext context) {
    return AppCard(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SupportCategoryIcon(category: ticket.category),
          const SizedBox(width: AppSpacing.s12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(ticket.subject, style: AppText.subtitle),
                const SizedBox(height: 2),
                Text(
                  '${ticket.categoryDisplay} · opened '
                  '${supportTimeAgo(ticket.createdAt)}',
                  style: AppText.caption,
                ),
                const SizedBox(height: AppSpacing.s8),
                SupportStatusBadge(
                    status: ticket.status, label: ticket.statusDisplay),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Same bubbles as Chat: your messages `brand950` with white text on the
/// right; the support team's `surface` + border with `title` text on the
/// left. 16px corners, 4px on the tail side.
class _MessageBubble extends StatelessWidget {
  final String authorName;
  final bool isAdmin;
  final String body;
  final List<TicketAttachment> attachments;
  final DateTime createdAt;

  const _MessageBubble({
    required this.authorName,
    required this.isAdmin,
    required this.body,
    required this.attachments,
    required this.createdAt,
  });

  @override
  Widget build(BuildContext context) {
    final mine = !isAdmin;
    final fg = mine ? AppColors.surface : AppColors.title;
    final meta = mine
        ? AppColors.surface.withValues(alpha: 0.7)
        : AppColors.muted;
    return Align(
      alignment: mine ? Alignment.centerRight : Alignment.centerLeft,
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxWidth: MediaQuery.sizeOf(context).width * 0.8,
        ),
        child: Container(
          margin: const EdgeInsets.only(bottom: AppSpacing.s12),
          padding: const EdgeInsets.fromLTRB(
              AppSpacing.s12, AppSpacing.s8, AppSpacing.s12, AppSpacing.s12),
          decoration: BoxDecoration(
            color: mine ? AppColors.brand950 : AppColors.surface,
            border: mine ? null : Border.all(color: AppColors.border),
            borderRadius: BorderRadius.only(
              topLeft: const Radius.circular(AppRadius.lg),
              topRight: const Radius.circular(AppRadius.lg),
              bottomLeft: Radius.circular(mine ? AppRadius.lg : 4),
              bottomRight: Radius.circular(mine ? 4 : AppRadius.lg),
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (isAdmin) ...[
                    const Icon(Icons.support_agent_rounded,
                        size: 14, color: AppColors.brand600),
                    const SizedBox(width: AppSpacing.s4),
                  ],
                  Flexible(
                    child: Text(
                      isAdmin ? 'NidusJob Support' : 'You',
                      style: AppText.caption.copyWith(
                        color: mine ? AppColors.mint200 : AppColors.brand700,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                  const SizedBox(width: AppSpacing.s8),
                  Text(
                    supportTimeAgo(createdAt),
                    style: AppText.caption.copyWith(color: meta),
                  ),
                ],
              ),
              if (body.isNotEmpty) ...[
                const SizedBox(height: AppSpacing.s4),
                SelectableText(body, style: AppText.body.copyWith(color: fg)),
              ],
              for (final a in attachments)
                AttachmentTile(attachment: a, onDark: mine),
            ],
          ),
        ),
      ),
    );
  }
}

class _ClosedBanner extends StatelessWidget {
  const _ClosedBanner();

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      top: false,
      child: Container(
        width: double.infinity,
        margin: const EdgeInsets.fromLTRB(
            AppSpacing.s16, 0, AppSpacing.s16, AppSpacing.s12),
        padding: const EdgeInsets.all(AppSpacing.s12),
        decoration: const BoxDecoration(
          color: AppColors.sunken,
          borderRadius: AppRadius.mdAll,
        ),
        child: Row(
          children: [
            const Icon(Icons.lock_outline_rounded,
                size: 18, color: AppColors.muted),
            const SizedBox(width: AppSpacing.s8),
            Expanded(
              child: Text(
                'This ticket is closed. If you still need help, open a new '
                'ticket.',
                style: AppText.label,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ResolvedBanner extends ConsumerStatefulWidget {
  final int ticketId;
  const _ResolvedBanner({required this.ticketId});

  @override
  ConsumerState<_ResolvedBanner> createState() => _ResolvedBannerState();
}

class _ResolvedBannerState extends ConsumerState<_ResolvedBanner> {
  bool _busy = false;

  Future<void> _reopen() async {
    setState(() => _busy = true);
    final err = await ref
        .read(supportTicketDetailProvider(widget.ticketId).notifier)
        .reopen();
    if (!mounted) return;
    setState(() => _busy = false);
    if (err != null) context.showErrorSnackBar(err);
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.fromLTRB(
          AppSpacing.s16, 0, AppSpacing.s16, AppSpacing.s8),
      padding: const EdgeInsets.fromLTRB(
          AppSpacing.s12, AppSpacing.s4, AppSpacing.s4, AppSpacing.s4),
      decoration: const BoxDecoration(
        color: AppColors.mint50,
        borderRadius: AppRadius.mdAll,
      ),
      child: Row(
        children: [
          const Icon(Icons.check_circle_outline_rounded,
              size: 18, color: AppColors.success),
          const SizedBox(width: AppSpacing.s8),
          Expanded(
            child: Text(
              'This ticket is resolved. Reply below or reopen it.',
              style: AppText.caption.copyWith(color: AppColors.successText),
            ),
          ),
          TextButton(
            onPressed: _busy ? null : _reopen,
            child: _busy
                ? const SizedBox(
                    width: 16,
                    height: 16,
                    child: CircularProgressIndicator(
                        strokeWidth: 2, color: AppColors.brand600),
                  )
                : const Text('Reopen'),
          ),
        ],
      ),
    );
  }
}

class _ReplyComposer extends ConsumerStatefulWidget {
  final int ticketId;
  const _ReplyComposer({required this.ticketId});

  @override
  ConsumerState<_ReplyComposer> createState() => _ReplyComposerState();
}

class _ReplyComposerState extends ConsumerState<_ReplyComposer> {
  final _ctrl = TextEditingController();
  List<PlatformFile> _files = [];
  bool _sending = false;

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  bool get _canSend =>
      !_sending && (_ctrl.text.trim().isNotEmpty || _files.isNotEmpty);

  Future<void> _attach() async {
    final files = await pickSupportFiles(context, _files);
    if (mounted) setState(() => _files = files);
  }

  Future<void> _send() async {
    setState(() => _sending = true);
    final err = await ref
        .read(supportTicketDetailProvider(widget.ticketId).notifier)
        .reply(_ctrl.text.trim(), files: _files);
    if (!mounted) return;
    setState(() => _sending = false);
    if (err != null) {
      context.showErrorSnackBar(err);
      return;
    }
    _ctrl.clear();
    setState(() => _files = []);
    FocusScope.of(context).unfocus();
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(
        color: AppColors.surface,
        border: Border(top: BorderSide(color: AppColors.border)),
      ),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(
              AppSpacing.s4, AppSpacing.s8, AppSpacing.s12, AppSpacing.s8),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (_files.isNotEmpty)
                Padding(
                  padding: const EdgeInsets.fromLTRB(
                      AppSpacing.s12, 0, 0, AppSpacing.s8),
                  child: Wrap(
                    spacing: AppSpacing.s8,
                    runSpacing: AppSpacing.s8,
                    children: [
                      for (final f in _files)
                        PickedFileChip(
                          file: f,
                          onRemove: _sending
                              ? null
                              : () => setState(() => _files =
                                  _files.where((x) => x != f).toList()),
                        ),
                    ],
                  ),
                ),
              Row(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  IconButton(
                    tooltip: 'Attach files',
                    onPressed: _sending ? null : _attach,
                    icon: const Icon(Icons.attach_file_rounded,
                        color: AppColors.muted),
                  ),
                  Expanded(
                    child: TextField(
                      controller: _ctrl,
                      enabled: !_sending,
                      minLines: 1,
                      maxLines: 5,
                      textCapitalization: TextCapitalization.sentences,
                      onChanged: (_) => setState(() {}),
                      style: AppText.body.copyWith(color: AppColors.title),
                      decoration: const InputDecoration(
                        hintText: 'Write a reply…',
                        filled: true,
                        fillColor: AppColors.sunken,
                        isDense: true,
                        contentPadding: EdgeInsets.symmetric(
                            horizontal: AppSpacing.s16, vertical: 12),
                        border: OutlineInputBorder(
                          borderRadius: AppRadius.lgAll,
                          borderSide: BorderSide.none,
                        ),
                        enabledBorder: OutlineInputBorder(
                          borderRadius: AppRadius.lgAll,
                          borderSide: BorderSide.none,
                        ),
                        focusedBorder: OutlineInputBorder(
                          borderRadius: AppRadius.lgAll,
                          borderSide: BorderSide.none,
                        ),
                        disabledBorder: OutlineInputBorder(
                          borderRadius: AppRadius.lgAll,
                          borderSide: BorderSide.none,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: AppSpacing.s8),
                  // 44px send button, like Chat's composer.
                  Material(
                    color: _canSend || _sending
                        ? AppColors.brand950
                        : AppColors.sunken,
                    shape: const CircleBorder(),
                    clipBehavior: Clip.antiAlias,
                    child: InkWell(
                      onTap: _canSend ? _send : null,
                      child: Tooltip(
                        message: 'Send',
                        child: SizedBox(
                          width: 44,
                          height: 44,
                          child: Center(
                            child: _sending
                                ? const SizedBox(
                                    width: 18,
                                    height: 18,
                                    child: CircularProgressIndicator(
                                        strokeWidth: 2,
                                        color: AppColors.surface),
                                  )
                                : Icon(
                                    Icons.send_rounded,
                                    size: 20,
                                    color: _canSend
                                        ? AppColors.surface
                                        : AppColors.subtle,
                                  ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Header card + three bubble shapes while the ticket loads.
class _ThreadSkeleton extends StatelessWidget {
  const _ThreadSkeleton();

  @override
  Widget build(BuildContext context) {
    Widget bubble(double w, double h, {bool right = false}) => Align(
          alignment: right ? Alignment.centerRight : Alignment.centerLeft,
          child: Padding(
            padding: const EdgeInsets.only(bottom: AppSpacing.s12),
            child: SkeletonBox(width: w, height: h, radius: AppRadius.lgAll),
          ),
        );
    return ListView(
      physics: const NeverScrollableScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(
          AppSpacing.s16, AppSpacing.s12, AppSpacing.s16, 0),
      children: [
        const AppCard(
          child: Row(
            children: [
              SkeletonBox(width: 40, height: 40),
              SizedBox(width: AppSpacing.s12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    SkeletonBox(width: 180, height: 14),
                    SizedBox(height: AppSpacing.s8),
                    SkeletonBox(width: 120, height: 12),
                  ],
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: AppSpacing.s16),
        bubble(240, 72, right: true),
        bubble(220, 56),
        bubble(180, 48, right: true),
      ],
    );
  }
}
