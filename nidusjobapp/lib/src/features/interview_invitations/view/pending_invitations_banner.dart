import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:nidusjob_mobile/src/const/app_colors.dart';
import 'package:nidusjob_mobile/src/features/interview_invitations/provider/interview_invitations_provider.dart';
import 'package:nidusjob_mobile/src/features/interview_invitations/view/interview_invitations_view.dart';

/// Feed card shown only while invitations are waiting for a reply.
class PendingInvitationsBanner extends ConsumerWidget {
  const PendingInvitationsBanner({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final count = ref.watch(pendingInvitationCountProvider);
    if (count == 0) return const SizedBox.shrink();

    return Padding(
      padding: const EdgeInsets.only(bottom: 24),
      child: GestureDetector(
        onTap: () => context.push(InterviewInvitationsView.routePath),
        child: Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: AppColors.warningSoft,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: AppColors.border, width: 1.5),
          ),
          child: Row(
            children: [
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: AppColors.surface,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: const Icon(Icons.event_available_rounded,
                    color: AppColors.warningText),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      count == 1
                          ? 'You have an interview invitation'
                          : 'You have $count interview invitations',
                      style: const TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w800,
                        color: AppColors.black87,
                      ),
                    ),
                    const SizedBox(height: 2),
                    const Text(
                      'Pick a time before the invitation expires.',
                      style: TextStyle(fontSize: 12, color: AppColors.warningText),
                    ),
                  ],
                ),
              ),
              const Icon(Icons.chevron_right_rounded, color: AppColors.warningText),
            ],
          ),
        ),
      ),
    );
  }
}
