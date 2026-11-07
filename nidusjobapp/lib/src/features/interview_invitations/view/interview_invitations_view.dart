import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:nidusjob_mobile/src/const/app_colors.dart';
import 'package:nidusjob_mobile/src/features/interview_invitations/model/interview_invitation_model.dart';
import 'package:nidusjob_mobile/src/features/interview_invitations/provider/interview_invitations_provider.dart';
import 'package:nidusjob_mobile/src/features/interview_invitations/view/invitation_detail_view.dart';
import 'package:nidusjob_mobile/src/widgets/app_header.dart';

class InterviewInvitationsView extends ConsumerStatefulWidget {
  const InterviewInvitationsView({super.key});

  static const routePath = '/interviews';

  @override
  ConsumerState<InterviewInvitationsView> createState() =>
      _InterviewInvitationsViewState();
}

class _InterviewInvitationsViewState
    extends ConsumerState<InterviewInvitationsView> {
  String? _status;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) ref.read(interviewInvitationsProvider.notifier).refresh();
    });
  }

  @override
  Widget build(BuildContext context) {
    final async = ref.watch(interviewInvitationsProvider);
    final all = async.asData?.value ?? const <InvitationRow>[];
    final rows =
        _status == null ? all : all.where((r) => r.status == _status).toList();

    return Scaffold(
      backgroundColor: const Color(0xFFF8F9FA),
      appBar: const AppHeader(title: 'Interview Invitations', showBell: false),
      body: Column(
        children: [
          _Tabs(
            selected: _status,
            counts: {
              for (final t in invitationStatusTabs)
                t.value: t.value == null
                    ? all.length
                    : all.where((r) => r.status == t.value).length,
            },
            onSelected: (s) => setState(() => _status = s),
          ),
          Expanded(
            child: async.isLoading && all.isEmpty
                ? const Center(
                    child: CircularProgressIndicator(color: AppColors.primary),
                  )
                : async.hasError && all.isEmpty
                    ? _Message(
                        icon: Icons.error_outline_rounded,
                        title: 'Could not load invitations',
                        subtitle: async.error.toString(),
                        action: TextButton(
                          onPressed: () => ref
                              .read(interviewInvitationsProvider.notifier)
                              .refresh(),
                          child: const Text('Retry'),
                        ),
                      )
                    : RefreshIndicator(
                        color: AppColors.primary,
                        onRefresh: () => ref
                            .read(interviewInvitationsProvider.notifier)
                            .refresh(),
                        child: rows.isEmpty
                            ? ListView(
                                physics: const AlwaysScrollableScrollPhysics(),
                                children: [
                                  SizedBox(
                                    height: 360,
                                    child: _Message(
                                      icon: Icons.event_available_outlined,
                                      title: all.isEmpty
                                          ? 'No interview invitations yet'
                                          : 'Nothing here',
                                      subtitle: all.isEmpty
                                          ? 'When an employer invites you, '
                                              'you can pick a time here.'
                                          : 'No invitations with this status.',
                                    ),
                                  ),
                                ],
                              )
                            : ListView.builder(
                                physics: const AlwaysScrollableScrollPhysics(),
                                padding:
                                    const EdgeInsets.fromLTRB(16, 4, 16, 100),
                                itemCount: rows.length,
                                itemBuilder: (_, i) => _InvitationCard(
                                  row: rows[i],
                                  onTap: () => context.push(
                                      InvitationDetailView.pathFor(
                                          rows[i].token)),
                                ),
                              ),
                      ),
          ),
        ],
      ),
    );
  }
}

class _Tabs extends StatelessWidget {
  final String? selected;
  final Map<String?, int> counts;
  final ValueChanged<String?> onSelected;

  const _Tabs({
    required this.selected,
    required this.counts,
    required this.onSelected,
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 52,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.fromLTRB(16, 10, 16, 6),
        itemCount: invitationStatusTabs.length,
        separatorBuilder: (_, _) => const SizedBox(width: 8),
        itemBuilder: (_, i) {
          final t = invitationStatusTabs[i];
          final isSelected = t.value == selected;
          final count = counts[t.value] ?? 0;
          return ChoiceChip(
            label: Text(count > 0 ? '${t.label} ($count)' : t.label),
            selected: isSelected,
            onSelected: (_) => onSelected(t.value),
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
            shape:
                RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
          );
        },
      ),
    );
  }
}

class InvitationStatusBadge extends StatelessWidget {
  final String status;
  const InvitationStatusBadge({super.key, required this.status});

  @override
  Widget build(BuildContext context) {
    final (Color fg, Color bg) = switch (status) {
      'pending' => (const Color(0xFFB45309), const Color(0xFFFEF3C7)),
      'accepted' => (AppColors.primaryDark, const Color(0xFFDCFCE7)),
      'declined' || 'cancelled' => (
          Colors.red.shade700,
          Colors.red.shade50,
        ),
      _ => (AppColors.grey600, AppColors.grey100),
    };
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration:
          BoxDecoration(color: bg, borderRadius: BorderRadius.circular(20)),
      child: Text(
        invitationStatusLabel(status),
        style: TextStyle(color: fg, fontSize: 11, fontWeight: FontWeight.w700),
      ),
    );
  }
}

class _InvitationCard extends StatelessWidget {
  final InvitationRow row;
  final VoidCallback onTap;

  const _InvitationCard({required this.row, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final fmt = DateFormat('EEE, d MMM · h:mm a');
    final (IconData icon, String text, Color color) = switch (row.status) {
      'accepted' when row.acceptedStart != null => (
          Icons.event_available_rounded,
          fmt.format(row.acceptedStart!),
          AppColors.primaryDark,
        ),
      'pending' => (
          Icons.schedule_rounded,
          [
            '${row.slotCount} time option${row.slotCount == 1 ? '' : 's'}',
            if (row.expiresAt != null)
              'reply by ${DateFormat('d MMM').format(row.expiresAt!)}',
          ].join(' · '),
          const Color(0xFFB45309),
        ),
      _ => (
          Icons.timer_outlined,
          '${row.durationMinutes} min interview',
          AppColors.grey500,
        ),
    };

    return GestureDetector(
      onTap: onTap,
      child: Container(
        margin: const EdgeInsets.only(bottom: 12),
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: row.isPending
                ? const Color(0xFFFDE68A)
                : AppColors.grey200,
            width: 1.5,
          ),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _CompanyAvatar(
              name: row.companyLabel,
              url: row.employer.avatarUrl,
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        child: Text(
                          row.title,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w700,
                            color: AppColors.black87,
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      InvitationStatusBadge(status: row.status),
                    ],
                  ),
                  const SizedBox(height: 4),
                  Text(
                    [row.jobTitle, row.companyLabel]
                        .where((s) => s.isNotEmpty)
                        .join(' · '),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(fontSize: 13, color: AppColors.grey600),
                  ),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      Icon(icon, size: 15, color: color),
                      const SizedBox(width: 6),
                      Expanded(
                        child: Text(
                          text,
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                            color: color,
                          ),
                        ),
                      ),
                      if (row.isPending)
                        const Text(
                          'Pick a time →',
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                            color: AppColors.primaryDark,
                          ),
                        ),
                    ],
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

class _CompanyAvatar extends StatelessWidget {
  final String name;
  final String? url;
  const _CompanyAvatar({required this.name, this.url});

  @override
  Widget build(BuildContext context) {
    final initial = name.isNotEmpty ? name[0].toUpperCase() : '?';
    final fallback = Center(
      child: Text(
        initial,
        style: const TextStyle(
          fontSize: 17,
          fontWeight: FontWeight.bold,
          color: AppColors.primaryDark,
        ),
      ),
    );
    return Container(
      width: 44,
      height: 44,
      decoration: BoxDecoration(
        color: AppColors.background,
        borderRadius: BorderRadius.circular(12),
      ),
      clipBehavior: Clip.antiAlias,
      child: url == null || url!.isEmpty
          ? fallback
          : Image.network(url!,
              fit: BoxFit.cover, errorBuilder: (_, _, _) => fallback),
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
              textAlign: TextAlign.center,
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
