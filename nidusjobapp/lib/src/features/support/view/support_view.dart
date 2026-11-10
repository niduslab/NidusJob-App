import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:nidusjob_mobile/src/const/app_colors.dart';
import 'package:nidusjob_mobile/src/const/app_text.dart';
import 'package:nidusjob_mobile/src/const/app_tokens.dart';
import 'package:nidusjob_mobile/src/features/support/model/support_ticket_model.dart';
import 'package:nidusjob_mobile/src/features/support/provider/support_provider.dart';
import 'package:nidusjob_mobile/src/features/support/view/support_ticket_view.dart';
import 'package:nidusjob_mobile/src/features/support/view/support_widgets.dart';
import 'package:nidusjob_mobile/src/utils/paginated_list.dart';
import 'package:nidusjob_mobile/src/utils/snack_utils.dart';
import 'package:nidusjob_mobile/src/widgets/app_blocks.dart';
import 'package:nidusjob_mobile/src/widgets/app_header.dart';
import 'package:nidusjob_mobile/src/widgets/app_states.dart';

class SupportView extends ConsumerStatefulWidget {
  const SupportView({super.key});

  static const routePath = '/support';

  @override
  ConsumerState<SupportView> createState() => _SupportViewState();
}

class _SupportViewState extends ConsumerState<SupportView> {
  final _scrollCtrl = ScrollController();

  @override
  void initState() {
    super.initState();
    _scrollCtrl.addListener(_onScroll);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) ref.read(supportTicketsProvider.notifier).refresh();
    });
  }

  @override
  void dispose() {
    _scrollCtrl.dispose();
    super.dispose();
  }

  void _onScroll() {
    if (_scrollCtrl.position.pixels >=
        _scrollCtrl.position.maxScrollExtent - 200) {
      ref.read(supportTicketsProvider.notifier).loadMore();
    }
  }

  Future<void> _newTicket() async {
    final created = await _NewTicketSheet.show(context);
    if (created == true && mounted) {
      context.showSuccessSnackBar(
          'Ticket created. Our team usually replies within 24 hours.');
    }
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(supportTicketsProvider);
    return Scaffold(
      backgroundColor: AppColors.canvas,
      appBar: const AppHeader(title: 'Help & support', showBell: false),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _newTicket,
        icon: const Icon(Icons.add_rounded),
        label: const Text('New ticket'),
      ),
      body: Column(
        children: [
          _StatusFilter(
            selected: state.filter,
            onSelected: (s) =>
                ref.read(supportTicketsProvider.notifier).setFilter(s),
          ),
          Expanded(child: _buildBody(state)),
        ],
      ),
    );
  }

  Widget _buildBody(BackendPaginatedState<SupportTicketModel> state) {
    if (state.isLoading) return const _TicketListSkeleton();
    if (state.error != null && state.items.isEmpty) {
      return AppErrorState(
        message: state.error!,
        onRetry: () => ref.read(supportTicketsProvider.notifier).refresh(),
      );
    }
    if (state.items.isEmpty) {
      return state.filter == null
          ? AppEmptyState(
              icon: Icons.support_agent_rounded,
              title: 'Need help?',
              message: 'Create a ticket and our support team will get '
                  'back to you.',
              actionLabel: 'Create a ticket',
              onAction: _newTicket,
            )
          : const AppEmptyState(
              icon: Icons.inbox_outlined,
              title: 'No tickets here',
              message: 'No tickets with this status.',
            );
    }

    return RefreshIndicator(
      color: AppColors.brand950,
      onRefresh: () => ref.read(supportTicketsProvider.notifier).refresh(),
      child: ListView.builder(
        controller: _scrollCtrl,
        physics: const AlwaysScrollableScrollPhysics(),
        padding: EdgeInsets.fromLTRB(AppSpacing.s16, AppSpacing.s4,
            AppSpacing.s16, 96 + MediaQuery.paddingOf(context).bottom),
        itemCount: state.items.length + (state.isLoadingMore ? 1 : 0),
        itemBuilder: (ctx, i) {
          if (i == state.items.length) return const _TicketCardSkeleton();
          final ticket = state.items[i];
          return _TicketCard(
            ticket: ticket,
            onTap: () =>
                context.push(SupportTicketView.pathFor(ticket.id)),
          );
        },
      ),
    );
  }
}

// ── Status filter chips ──────────────────────────────────────────────────────

class _StatusFilter extends StatelessWidget {
  final String? selected;
  final ValueChanged<String?> onSelected;

  const _StatusFilter({required this.selected, required this.onSelected});

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 60,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.fromLTRB(
            AppSpacing.s16, AppSpacing.s12, AppSpacing.s16, AppSpacing.s8),
        itemCount: supportTicketStatuses.length,
        separatorBuilder: (_, _) => const SizedBox(width: AppSpacing.s8),
        itemBuilder: (_, i) {
          final s = supportTicketStatuses[i];
          return FilterPill(
            label: s.label,
            selected: s.value == selected,
            onTap: () => onSelected(s.value),
          );
        },
      ),
    );
  }
}

// ── Ticket card ──────────────────────────────────────────────────────────────

/// One ticket. Unread: a `brand600` dot by the reference and the subject at
/// `title` colour (no coloured border).
class _TicketCard extends StatelessWidget {
  final SupportTicketModel ticket;
  final VoidCallback onTap;

  const _TicketCard({required this.ticket, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return AppCard(
      margin: const EdgeInsets.only(bottom: AppSpacing.s12),
      onTap: onTap,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SupportCategoryIcon(category: ticket.category),
          const SizedBox(width: AppSpacing.s12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Text(
                      ticket.ref,
                      style: AppText.caption.copyWith(
                        color: AppColors.brand700,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    if (ticket.unread) ...[
                      const SizedBox(width: AppSpacing.s8),
                      Container(
                        width: 8,
                        height: 8,
                        decoration: const BoxDecoration(
                          color: AppColors.brand600,
                          shape: BoxShape.circle,
                        ),
                      ),
                    ],
                    const Spacer(),
                    SupportStatusBadge(
                      status: ticket.status,
                      label: ticket.statusDisplay,
                    ),
                  ],
                ),
                const SizedBox(height: AppSpacing.s4),
                Text(
                  ticket.subject,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: AppText.subtitle.copyWith(
                    color: ticket.unread ? AppColors.title : AppColors.body,
                  ),
                ),
                const SizedBox(height: AppSpacing.s4),
                Text(
                  [
                    ticket.categoryDisplay,
                    if (ticket.replyCount > 0)
                      '${ticket.replyCount} '
                          '${ticket.replyCount == 1 ? 'reply' : 'replies'}',
                    supportTimeAgo(ticket.lastActivity),
                  ].where((s) => s.isNotEmpty).join(' · '),
                  style: AppText.caption,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _TicketCardSkeleton extends StatelessWidget {
  const _TicketCardSkeleton();

  @override
  Widget build(BuildContext context) {
    return const AppCard(
      margin: EdgeInsets.only(bottom: AppSpacing.s12),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SkeletonBox(width: 40, height: 40),
          SizedBox(width: AppSpacing.s12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                SkeletonBox(width: 80, height: 12),
                SizedBox(height: AppSpacing.s8),
                SkeletonBox(height: 14),
                SizedBox(height: AppSpacing.s8),
                SkeletonBox(width: 160, height: 12),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _TicketListSkeleton extends StatelessWidget {
  const _TicketListSkeleton();

  @override
  Widget build(BuildContext context) {
    return ListView.builder(
      physics: const NeverScrollableScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(
          AppSpacing.s16, AppSpacing.s4, AppSpacing.s16, 0),
      itemCount: 4,
      itemBuilder: (_, _) => const _TicketCardSkeleton(),
    );
  }
}

// ── New ticket sheet ─────────────────────────────────────────────────────────

class _NewTicketSheet extends ConsumerStatefulWidget {
  const _NewTicketSheet();

  static Future<bool?> show(BuildContext context) {
    final container = ProviderScope.containerOf(context);
    return showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      useRootNavigator: true,
      backgroundColor: Colors.transparent,
      builder: (_) => UncontrolledProviderScope(
        container: container,
        child: const _NewTicketSheet(),
      ),
    );
  }

  @override
  ConsumerState<_NewTicketSheet> createState() => _NewTicketSheetState();
}

class _NewTicketSheetState extends ConsumerState<_NewTicketSheet> {
  final _formKey = GlobalKey<FormState>();
  final _subjectCtrl = TextEditingController();
  final _descCtrl = TextEditingController();
  String? _category;
  List<PlatformFile> _files = [];
  bool _isSubmitting = false;

  @override
  void dispose() {
    _subjectCtrl.dispose();
    _descCtrl.dispose();
    super.dispose();
  }

  Future<void> _attach() async {
    final files = await pickSupportFiles(context, _files);
    if (mounted) setState(() => _files = files);
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _isSubmitting = true);
    final err = await ref.read(supportTicketsProvider.notifier).create(
          subject: _subjectCtrl.text.trim(),
          category: _category!,
          description: _descCtrl.text.trim(),
          files: _files,
        );
    if (!mounted) return;
    if (err != null) {
      setState(() => _isSubmitting = false);
      context.showErrorSnackBar(err);
    } else {
      Navigator.pop(context, true);
    }
  }

  InputDecoration _decoration(String hint) => InputDecoration(
        hintText: hint,
        filled: true,
        fillColor: AppColors.surface,
        contentPadding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.s16, vertical: AppSpacing.s12),
      );

  Widget _label(String text) => Padding(
        padding: const EdgeInsets.only(bottom: AppSpacing.s8),
        child: Text(
          text,
          style: AppText.label.copyWith(
            color: AppColors.title,
            fontWeight: FontWeight.w600,
          ),
        ),
      );

  String? _required(String? v) =>
      (v == null || v.trim().isEmpty) ? 'Required' : null;

  @override
  Widget build(BuildContext context) {
    final bottomInset = MediaQuery.viewInsetsOf(context).bottom;
    return DraggableScrollableSheet(
      initialChildSize: 0.9,
      minChildSize: 0.5,
      maxChildSize: 0.95,
      expand: false,
      builder: (_, scrollCtrl) => Container(
        decoration: const BoxDecoration(
          color: AppColors.surface,
          borderRadius:
              BorderRadius.vertical(top: Radius.circular(AppRadius.lg)),
        ),
        child: Column(
          children: [
            const Padding(
              padding: EdgeInsets.only(top: AppSpacing.s12),
              child: AppSheetHandle(),
            ),
            Expanded(
              child: SingleChildScrollView(
                controller: scrollCtrl,
                padding: EdgeInsets.fromLTRB(AppSpacing.s24, AppSpacing.s16,
                    AppSpacing.s24, AppSpacing.s24 + bottomInset),
                child: Form(
                  key: _formKey,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Text('New support ticket', style: AppText.headline),
                      const SizedBox(height: AppSpacing.s24),
                      _label('Subject'),
                      TextFormField(
                        controller: _subjectCtrl,
                        textCapitalization: TextCapitalization.sentences,
                        style: AppText.body.copyWith(color: AppColors.title),
                        decoration: _decoration('Brief summary of your issue'),
                        validator: _required,
                      ),
                      const SizedBox(height: AppSpacing.s16),
                      _label('Category'),
                      DropdownButtonFormField<String>(
                        initialValue: _category,
                        isExpanded: true,
                        decoration: _decoration('Select a category'),
                        borderRadius: AppRadius.mdAll,
                        dropdownColor: AppColors.surface,
                        icon: const Icon(Icons.expand_more_rounded,
                            color: AppColors.muted),
                        items: [
                          for (final c in supportTicketCategories)
                            DropdownMenuItem(
                              value: c.value,
                              child: Row(
                                children: [
                                  Icon(supportCategoryIcon(c.value),
                                      size: 18, color: AppColors.muted),
                                  const SizedBox(width: AppSpacing.s12),
                                  Flexible(
                                    child: Text(
                                      c.label,
                                      overflow: TextOverflow.ellipsis,
                                      style: AppText.body
                                          .copyWith(color: AppColors.title),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                        ],
                        onChanged: (v) => setState(() => _category = v),
                        validator: (v) =>
                            v == null ? 'Please select a category' : null,
                      ),
                      const SizedBox(height: AppSpacing.s16),
                      _label('Description'),
                      TextFormField(
                        controller: _descCtrl,
                        minLines: 5,
                        maxLines: 10,
                        textCapitalization: TextCapitalization.sentences,
                        style: AppText.body.copyWith(color: AppColors.title),
                        decoration:
                            _decoration('Describe your issue in detail…'),
                        validator: _required,
                      ),
                      const SizedBox(height: AppSpacing.s16),
                      Align(
                        alignment: Alignment.centerLeft,
                        child: OutlinedButton.icon(
                          onPressed: _isSubmitting ? null : _attach,
                          icon: const Icon(Icons.attach_file_rounded, size: 18),
                          label: const Text('Attach files'),
                        ),
                      ),
                      const SizedBox(height: AppSpacing.s8),
                      Text(supportAttachHint, style: AppText.caption),
                      if (_files.isNotEmpty) ...[
                        const SizedBox(height: AppSpacing.s8),
                        Wrap(
                          spacing: AppSpacing.s8,
                          runSpacing: AppSpacing.s8,
                          children: [
                            for (final f in _files)
                              PickedFileChip(
                                file: f,
                                onRemove: _isSubmitting
                                    ? null
                                    : () => setState(() => _files =
                                        _files.where((x) => x != f).toList()),
                              ),
                          ],
                        ),
                      ],
                      const SizedBox(height: AppSpacing.s16),
                      Container(
                        padding: const EdgeInsets.all(AppSpacing.s12),
                        decoration: const BoxDecoration(
                          color: AppColors.sunken,
                          borderRadius: AppRadius.mdAll,
                        ),
                        child: Row(
                          children: [
                            const Icon(Icons.schedule_rounded,
                                size: 18, color: AppColors.brand600),
                            const SizedBox(width: AppSpacing.s8),
                            Expanded(
                              child: Text(
                                'Our support team usually replies within '
                                '24 hours.',
                                style: AppText.caption
                                    .copyWith(color: AppColors.body),
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: AppSpacing.s24),
                      SizedBox(
                        height: 52,
                        child: FilledButton(
                          onPressed: _isSubmitting ? () {} : _submit,
                          child: _isSubmitting
                              ? const SizedBox(
                                  width: 20,
                                  height: 20,
                                  child: CircularProgressIndicator(
                                      color: AppColors.surface,
                                      strokeWidth: 2),
                                )
                              : const Text('Create ticket'),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
