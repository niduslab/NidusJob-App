import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:nidusjob_mobile/src/const/app_colors.dart';
import 'package:nidusjob_mobile/src/features/support/model/support_ticket_model.dart';
import 'package:nidusjob_mobile/src/features/support/provider/support_provider.dart';
import 'package:nidusjob_mobile/src/features/support/view/support_widgets.dart';
import 'package:nidusjob_mobile/src/utils/snack_utils.dart';
import 'package:nidusjob_mobile/src/widgets/app_header.dart';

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
      backgroundColor: const Color(0xFFF8F9FA),
      appBar: AppHeader(title: title, showBell: false),
      body: async.when(
        loading: () => const Center(
          child: CircularProgressIndicator(color: AppColors.primary),
        ),
        error: (e, _) => Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.error_outline_rounded,
                  size: 52, color: AppColors.grey300),
              const SizedBox(height: 10),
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
        data: (ticket) => Column(
          children: [
            Expanded(
              child: RefreshIndicator(
                color: AppColors.primary,
                onRefresh: () => ref.refresh(provider.future),
                child: ListView(
                  physics: const AlwaysScrollableScrollPhysics(),
                  padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
                  children: [
                    _Header(ticket: ticket),
                    const SizedBox(height: 16),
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
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.grey200),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SupportCategoryIcon(category: ticket.category, size: 42),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  ticket.subject,
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                    color: AppColors.black87,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  '${ticket.categoryDisplay} · opened '
                  '${supportTimeAgo(ticket.createdAt)}',
                  style: TextStyle(fontSize: 12, color: AppColors.grey500),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          SupportStatusBadge(status: ticket.status, label: ticket.statusDisplay),
        ],
      ),
    );
  }
}

/// User messages on the right (brand color), support team on the left.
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
    final fg = mine ? Colors.white : AppColors.black87;
    return Align(
      alignment: mine ? Alignment.centerRight : Alignment.centerLeft,
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxWidth: MediaQuery.sizeOf(context).width * 0.82,
        ),
        child: Container(
          margin: const EdgeInsets.only(bottom: 12),
          padding: const EdgeInsets.fromLTRB(14, 10, 14, 10),
          decoration: BoxDecoration(
            color: mine ? AppColors.primaryDark : Colors.white,
            border: mine ? null : Border.all(color: AppColors.grey200),
            borderRadius: BorderRadius.only(
              topLeft: const Radius.circular(14),
              topRight: const Radius.circular(14),
              bottomLeft: Radius.circular(mine ? 14 : 4),
              bottomRight: Radius.circular(mine ? 4 : 14),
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
                        size: 14, color: AppColors.primary),
                    const SizedBox(width: 4),
                  ],
                  Flexible(
                    child: Text(
                      isAdmin ? 'NidusJob Support' : 'You',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        color: mine
                            ? Colors.white.withValues(alpha: 0.85)
                            : AppColors.primary,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Text(
                    supportTimeAgo(createdAt),
                    style: TextStyle(
                      fontSize: 11,
                      color: mine
                          ? Colors.white.withValues(alpha: 0.6)
                          : AppColors.grey500,
                    ),
                  ),
                ],
              ),
              if (body.isNotEmpty) ...[
                const SizedBox(height: 4),
                SelectableText(
                  body,
                  style: TextStyle(fontSize: 14, height: 1.45, color: fg),
                ),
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
        margin: const EdgeInsets.fromLTRB(16, 0, 16, 12),
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: AppColors.grey100,
          borderRadius: BorderRadius.circular(12),
        ),
        child: Row(
          children: [
            Icon(Icons.lock_outline_rounded,
                size: 18, color: AppColors.grey600),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                'This ticket is closed. If you still need help, please open '
                'a new ticket.',
                style: TextStyle(fontSize: 13, color: AppColors.grey600),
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
      margin: const EdgeInsets.fromLTRB(16, 0, 16, 8),
      padding: const EdgeInsets.fromLTRB(14, 8, 8, 8),
      decoration: BoxDecoration(
        color: const Color(0xFFFFFBEB),
        border: Border.all(color: const Color(0xFFFDE68A)),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        children: [
          const Icon(Icons.replay_rounded, size: 18, color: Color(0xFFD97706)),
          const SizedBox(width: 10),
          const Expanded(
            child: Text(
              'This ticket is resolved. Reply below or reopen it.',
              style: TextStyle(fontSize: 12, color: Color(0xFF92400E)),
            ),
          ),
          TextButton(
            onPressed: _busy ? null : _reopen,
            child: _busy
                ? const SizedBox(
                    width: 16,
                    height: 16,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Text('Reopen',
                    style: TextStyle(
                        color: Color(0xFFB45309),
                        fontWeight: FontWeight.bold)),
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
      decoration: BoxDecoration(
        color: Colors.white,
        border: Border(top: BorderSide(color: AppColors.grey200)),
      ),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(8, 8, 8, 8),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (_files.isNotEmpty)
                Padding(
                  padding: const EdgeInsets.fromLTRB(8, 0, 8, 6),
                  child: Wrap(
                    spacing: 6,
                    runSpacing: 6,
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
                    icon: Icon(Icons.attach_file_rounded,
                        color: AppColors.grey600),
                  ),
                  Expanded(
                    child: TextField(
                      controller: _ctrl,
                      enabled: !_sending,
                      minLines: 1,
                      maxLines: 5,
                      textCapitalization: TextCapitalization.sentences,
                      onChanged: (_) => setState(() {}),
                      decoration: InputDecoration(
                        hintText: 'Write a reply…',
                        hintStyle:
                            TextStyle(color: AppColors.grey400, fontSize: 14),
                        filled: true,
                        fillColor: const Color(0xFFF4F6F9),
                        isDense: true,
                        contentPadding: const EdgeInsets.symmetric(
                            horizontal: 14, vertical: 10),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(20),
                          borderSide: BorderSide.none,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 4),
                  IconButton(
                    tooltip: 'Send',
                    onPressed: _canSend ? _send : null,
                    icon: _sending
                        ? const SizedBox(
                            width: 20,
                            height: 20,
                            child: CircularProgressIndicator(
                                strokeWidth: 2, color: AppColors.primary),
                          )
                        : Icon(
                            Icons.send_rounded,
                            color: _canSend
                                ? AppColors.primaryDark
                                : AppColors.grey400,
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
