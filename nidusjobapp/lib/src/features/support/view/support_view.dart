import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:nidusjob_mobile/src/const/app_colors.dart';
import 'package:nidusjob_mobile/src/features/support/model/support_ticket_model.dart';
import 'package:nidusjob_mobile/src/features/support/provider/support_provider.dart';
import 'package:nidusjob_mobile/src/features/support/view/support_ticket_view.dart';
import 'package:nidusjob_mobile/src/features/support/view/support_widgets.dart';
import 'package:nidusjob_mobile/src/utils/paginated_list.dart';
import 'package:nidusjob_mobile/src/utils/snack_utils.dart';
import 'package:nidusjob_mobile/src/widgets/app_header.dart';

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
      backgroundColor: const Color(0xFFF8F9FA),
      appBar: const AppHeader(title: 'Help & Support', showBell: false),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _newTicket,
        backgroundColor: AppColors.primaryDark,
        foregroundColor: Colors.white,
        elevation: 3,
        icon: const Icon(Icons.add_rounded),
        label: const Text('New Ticket',
            style: TextStyle(fontWeight: FontWeight.w600)),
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
    if (state.isLoading) {
      return const Center(
        child: CircularProgressIndicator(color: AppColors.primary),
      );
    }
    if (state.error != null && state.items.isEmpty) {
      return _Message(
        icon: Icons.error_outline_rounded,
        title: 'Could not load tickets',
        subtitle: state.error!,
        action: TextButton(
          onPressed: () => ref.read(supportTicketsProvider.notifier).refresh(),
          child: const Text('Retry'),
        ),
      );
    }
    if (state.items.isEmpty) {
      return state.filter == null
          ? _Message(
              icon: Icons.support_agent_rounded,
              title: 'Need help?',
              subtitle: 'Create a ticket and our support team will get '
                  'back to you.',
              action: TextButton(
                onPressed: _newTicket,
                child: const Text('Create a ticket'),
              ),
            )
          : const _Message(
              icon: Icons.inbox_outlined,
              title: 'No tickets here',
              subtitle: 'No tickets with this status.',
            );
    }

    return RefreshIndicator(
      color: AppColors.primary,
      onRefresh: () => ref.read(supportTicketsProvider.notifier).refresh(),
      child: ListView.builder(
        controller: _scrollCtrl,
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(16, 4, 16, 100),
        itemCount: state.items.length + (state.isLoadingMore ? 1 : 0),
        itemBuilder: (ctx, i) {
          if (i == state.items.length) {
            return const Padding(
              padding: EdgeInsets.symmetric(vertical: 16),
              child: Center(
                child: CircularProgressIndicator(
                    color: AppColors.primary, strokeWidth: 2),
              ),
            );
          }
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
      height: 52,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.fromLTRB(16, 10, 16, 6),
        itemCount: supportTicketStatuses.length,
        separatorBuilder: (_, _) => const SizedBox(width: 8),
        itemBuilder: (_, i) {
          final s = supportTicketStatuses[i];
          final isSelected = s.value == selected;
          return ChoiceChip(
            label: Text(s.label),
            selected: isSelected,
            onSelected: (_) => onSelected(s.value),
            showCheckmark: false,
            labelStyle: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w600,
              color: isSelected ? Colors.white : AppColors.grey600,
            ),
            selectedColor: AppColors.primaryDark,
            backgroundColor: Colors.white,
            side: BorderSide(
              color: isSelected ? AppColors.primaryDark : AppColors.grey200,
            ),
            shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(20)),
          );
        },
      ),
    );
  }
}

// ── Ticket card ──────────────────────────────────────────────────────────────

class _TicketCard extends StatelessWidget {
  final SupportTicketModel ticket;
  final VoidCallback onTap;

  const _TicketCard({required this.ticket, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        margin: const EdgeInsets.only(bottom: 12),
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: ticket.unread
                ? AppColors.primary.withValues(alpha: 0.5)
                : AppColors.grey200,
            width: 1.5,
          ),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SupportCategoryIcon(category: ticket.category),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Text(
                        ticket.ref,
                        style: const TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                          color: AppColors.primary,
                        ),
                      ),
                      if (ticket.unread) ...[
                        const SizedBox(width: 6),
                        Container(
                          width: 8,
                          height: 8,
                          decoration: const BoxDecoration(
                            color: AppColors.primary,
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
                  const SizedBox(height: 6),
                  Text(
                    ticket.subject,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 15,
                      fontWeight:
                          ticket.unread ? FontWeight.w800 : FontWeight.w600,
                      color: AppColors.black87,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    [
                      ticket.categoryDisplay,
                      if (ticket.replyCount > 0)
                        '${ticket.replyCount} '
                            '${ticket.replyCount == 1 ? 'reply' : 'replies'}',
                      supportTimeAgo(ticket.lastActivity),
                    ].where((s) => s.isNotEmpty).join(' · '),
                    style: TextStyle(fontSize: 12, color: AppColors.grey500),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Message extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  final Widget? action;

  const _Message({
    required this.icon,
    required this.title,
    required this.subtitle,
    this.action,
  });

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 56, color: AppColors.grey300),
            const SizedBox(height: 12),
            Text(
              title,
              style: const TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.bold,
                color: AppColors.black87,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              subtitle,
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 13, color: AppColors.grey500),
            ),
            if (action != null) ...[const SizedBox(height: 8), action!],
          ],
        ),
      ),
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
        hintStyle: TextStyle(color: AppColors.grey400, fontSize: 14),
        filled: true,
        fillColor: const Color(0xFFF4F6F9),
        contentPadding:
            const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide.none,
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: Colors.red.shade400, width: 1),
        ),
        focusedErrorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: Colors.red.shade400, width: 1.5),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: AppColors.primary, width: 1.5),
        ),
      );

  Widget _label(String text) => Padding(
        padding: const EdgeInsets.only(bottom: 6),
        child: Text(
          text,
          style: const TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w600,
            color: Color(0xFF3A4A5C),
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
          color: Colors.white,
          borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
        ),
        child: Column(
          children: [
            Container(
              margin: const EdgeInsets.only(top: 12, bottom: 4),
              width: 40,
              height: 4,
              decoration: BoxDecoration(
                color: AppColors.grey300,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
            Expanded(
              child: SingleChildScrollView(
                controller: scrollCtrl,
                padding: EdgeInsets.fromLTRB(24, 16, 24, 24 + bottomInset),
                child: Form(
                  key: _formKey,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      const Text(
                        'New Support Ticket',
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                          color: Color(0xFF0A1F24),
                        ),
                      ),
                      const SizedBox(height: 20),
                      _label('Subject'),
                      TextFormField(
                        controller: _subjectCtrl,
                        textCapitalization: TextCapitalization.sentences,
                        decoration: _decoration('Brief summary of your issue'),
                        validator: _required,
                      ),
                      const SizedBox(height: 14),
                      _label('Category'),
                      DropdownButtonFormField<String>(
                        initialValue: _category,
                        isExpanded: true,
                        decoration: _decoration('Select a category'),
                        items: [
                          for (final c in supportTicketCategories)
                            DropdownMenuItem(
                              value: c.value,
                              child: Row(
                                children: [
                                  Icon(supportCategoryIcon(c.value),
                                      size: 18, color: AppColors.grey600),
                                  const SizedBox(width: 10),
                                  Text(c.label),
                                ],
                              ),
                            ),
                        ],
                        onChanged: (v) => setState(() => _category = v),
                        validator: (v) =>
                            v == null ? 'Please select a category' : null,
                      ),
                      const SizedBox(height: 14),
                      _label('Description'),
                      TextFormField(
                        controller: _descCtrl,
                        minLines: 5,
                        maxLines: 10,
                        textCapitalization: TextCapitalization.sentences,
                        decoration:
                            _decoration('Describe your issue in detail…'),
                        validator: _required,
                      ),
                      const SizedBox(height: 14),
                      Align(
                        alignment: Alignment.centerLeft,
                        child: OutlinedButton.icon(
                          onPressed: _isSubmitting ? null : _attach,
                          icon: const Icon(Icons.attach_file_rounded, size: 18),
                          label: const Text('Attach files'),
                          style: OutlinedButton.styleFrom(
                            foregroundColor: AppColors.black87,
                            side: BorderSide(color: AppColors.grey300),
                            shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(10)),
                          ),
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        supportAttachHint,
                        style: TextStyle(fontSize: 11, color: AppColors.grey500),
                      ),
                      if (_files.isNotEmpty) ...[
                        const SizedBox(height: 8),
                        Wrap(
                          spacing: 6,
                          runSpacing: 6,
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
                      const SizedBox(height: 18),
                      Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: const Color(0xFFECFDF3),
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: const Row(
                          children: [
                            Icon(Icons.schedule_rounded,
                                size: 16, color: AppColors.primaryDark),
                            SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                'Once submitted, our support team typically '
                                'replies within 24 hours.',
                                style: TextStyle(
                                  fontSize: 12,
                                  color: AppColors.primaryDark,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 20),
                      SizedBox(
                        height: 52,
                        child: ElevatedButton(
                          onPressed: _isSubmitting ? null : _submit,
                          style: ElevatedButton.styleFrom(
                            backgroundColor: AppColors.primaryDark,
                            foregroundColor: Colors.white,
                            disabledBackgroundColor:
                                AppColors.primaryDark.withValues(alpha: 0.5),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(14),
                            ),
                            elevation: 0,
                          ),
                          child: _isSubmitting
                              ? const SizedBox(
                                  width: 20,
                                  height: 20,
                                  child: CircularProgressIndicator(
                                      color: Colors.white, strokeWidth: 2),
                                )
                              : const Text(
                                  'Create Ticket',
                                  style: TextStyle(
                                      fontSize: 16,
                                      fontWeight: FontWeight.w600),
                                ),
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
