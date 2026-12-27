import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:nidusjob_mobile/src/const/app_colors.dart';
import 'package:nidusjob_mobile/src/const/app_text.dart';
import 'package:nidusjob_mobile/src/const/app_tokens.dart';
import 'package:nidusjob_mobile/src/features/messaging/model/blocked_user_model.dart';
import 'package:nidusjob_mobile/src/features/messaging/provider/messaging_provider.dart';
import 'package:nidusjob_mobile/src/features/messaging/view/chat_thread_view.dart'
    show ChatAvatar;
import 'package:nidusjob_mobile/src/utils/snack_utils.dart';
import 'package:nidusjob_mobile/src/widgets/app_header.dart';
import 'package:nidusjob_mobile/src/widgets/app_states.dart';

/// People the user blocked, with Unblock. Reached from Settings.
class BlockedUsersView extends ConsumerStatefulWidget {
  static const routePath = '/settings/blocked-users';
  const BlockedUsersView({super.key});

  @override
  ConsumerState<BlockedUsersView> createState() => _BlockedUsersViewState();
}

class _BlockedUsersViewState extends ConsumerState<BlockedUsersView> {
  int? _busyId;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) ref.read(blockedUsersProvider.notifier).refresh();
    });
  }

  Future<void> _unblock(BlockedUserModel u) async {
    if (_busyId != null) return;
    setState(() => _busyId = u.userId);
    final err = await ref.read(blockedUsersProvider.notifier).unblock(u.userId);
    if (!mounted) return;
    setState(() => _busyId = null);
    if (err != null) {
      context.showErrorSnackBar(err);
    } else {
      context.showSuccessSnackBar('${u.fullName} is unblocked.');
    }
  }

  @override
  Widget build(BuildContext context) {
    final blocked = ref.watch(blockedUsersProvider);
    return Scaffold(
      backgroundColor: AppColors.canvas,
      appBar: const AppHeader(title: 'Blocked users', showBell: false),
      body: switch (blocked) {
        AsyncValue(:final value?) => value.isEmpty
            ? const AppEmptyState(
                icon: Icons.block_rounded,
                title: 'No blocked users',
                message: 'People you block can no longer message you. '
                    'You can block someone from the menu in their chat.',
              )
            : ListView.separated(
                padding: const EdgeInsets.all(AppSpacing.s16),
                itemCount: value.length,
                separatorBuilder: (_, _) =>
                    const SizedBox(height: AppSpacing.s8),
                itemBuilder: (_, i) {
                  final u = value[i];
                  return Container(
                    padding: const EdgeInsets.all(AppSpacing.s12),
                    decoration: BoxDecoration(
                      color: AppColors.surface,
                      borderRadius: AppRadius.mdAll,
                      border: Border.all(color: AppColors.border),
                    ),
                    child: Row(
                      children: [
                        ChatAvatar(initials: u.initials, size: 40),
                        const SizedBox(width: AppSpacing.s12),
                        Expanded(
                          child: Text(u.fullName,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: AppText.subtitle),
                        ),
                        OutlinedButton(
                          onPressed:
                              _busyId == null ? () => _unblock(u) : null,
                          child: _busyId == u.userId
                              ? const SizedBox(
                                  width: 16,
                                  height: 16,
                                  child: CircularProgressIndicator(
                                      strokeWidth: 2))
                              : const Text('Unblock'),
                        ),
                      ],
                    ),
                  );
                },
              ),
        AsyncValue(:final error?) when !blocked.isLoading => AppErrorState(
            message: '$error',
            onRetry: () => ref.read(blockedUsersProvider.notifier).refresh(),
          ),
        _ => const Center(child: CircularProgressIndicator()),
      },
    );
  }
}
