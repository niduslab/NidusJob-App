import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:nidusjob_mobile/src/features/interview_invitations/model/interview_invitation_model.dart';
import 'package:nidusjob_mobile/src/features/interview_invitations/repository/interview_invitation_repository.dart';
import 'package:nidusjob_mobile/src/network/dio_provider.dart';

final interviewInvitationRepositoryProvider =
    Provider<InterviewInvitationRepository>(
  (ref) => InterviewInvitationRepository(dio: ref.read(dioProvider)),
);

/// All of the user's invitations. The endpoint isn't paginated, so status
/// tabs filter locally and the counts stay correct.
class InterviewInvitationsNotifier extends AsyncNotifier<List<InvitationRow>> {
  @override
  Future<List<InvitationRow>> build() async {
    final result =
        await ref.read(interviewInvitationRepositoryProvider).getMine();
    return result.fold((f) => throw f.message, (rows) {
      // Action-needed first, then newest.
      rows.sort((a, b) {
        if (a.isPending != b.isPending) return a.isPending ? -1 : 1;
        final at = a.sentAt ?? DateTime(0);
        final bt = b.sentAt ?? DateTime(0);
        return bt.compareTo(at);
      });
      return rows;
    });
  }

  Future<void> refresh() async {
    state = await AsyncValue.guard(build);
  }
}

final interviewInvitationsProvider =
    AsyncNotifierProvider<InterviewInvitationsNotifier, List<InvitationRow>>(
  InterviewInvitationsNotifier.new,
);

/// Invitations still waiting for the user to pick a time.
final pendingInvitationCountProvider = Provider<int>((ref) {
  final rows = ref.watch(interviewInvitationsProvider).asData?.value;
  return rows?.where((r) => r.isPending).length ?? 0;
});

final invitationByTokenProvider = FutureProvider.autoDispose
    .family<InterviewInvitation, String>((ref, token) async {
  final result =
      await ref.read(interviewInvitationRepositoryProvider).getByToken(token);
  return result.fold((f) => throw f.message, (inv) => inv);
});
