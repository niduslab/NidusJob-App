import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:nidusjob_mobile/src/features/assistant/model/assistant_models.dart';
import 'package:nidusjob_mobile/src/features/assistant/repository/assistant_repository.dart';
import 'package:nidusjob_mobile/src/network/dio_provider.dart';

final assistantRepositoryProvider = Provider<AssistantRepository>(
  (ref) => AssistantRepository(dio: ref.watch(dioProvider)),
);

// ── Access (plan, messages left) ─────────────────────────────────────────────

/// Kept alive (Home card + chat share it); cleared on logout.
final assistantAccessProvider = FutureProvider<AssistantAccess>((ref) async {
  final result = await ref.watch(assistantRepositoryProvider).getAccess();
  return result.fold((f) => throw f.message, (a) => a);
});

// ── Chat history ──────────────────────────────────────────────────────────────

final assistantConversationsProvider =
    FutureProvider.autoDispose<List<AssistantConversationSummary>>((ref) async {
  final result =
      await ref.watch(assistantRepositoryProvider).getConversations();
  return result.fold((f) => throw f.message, (list) => list);
});

// ── The open chat ─────────────────────────────────────────────────────────────

/// A message on its way, or one that just failed.
class PendingTurn {
  final String text;
  final int? resumeId;
  final String? attachmentName;
  final String? error;

  /// False when sending again can't help (out of messages, no access).
  final bool retryable;

  const PendingTurn({
    required this.text,
    this.resumeId,
    this.attachmentName,
    this.error,
    this.retryable = true,
  });

  PendingTurn failed(String message, {required bool retryable}) => PendingTurn(
        text: text,
        resumeId: resumeId,
        attachmentName: attachmentName,
        error: message,
        retryable: retryable,
      );
}

class AssistantChatState {
  /// null = a new chat (welcome screen).
  final int? conversationId;
  final String title;
  final List<AssistantMessage> messages;
  final bool loading;
  final String? loadError;
  final bool notFound;
  final PendingTurn? pending;

  /// Confirm cards decided in this session: action id → status.
  final Map<int, AssistantActionStatus> decisions;

  /// Confirm cards waiting for the server: action id → confirm?
  final Map<int, bool> deciding;

  const AssistantChatState({
    this.conversationId,
    this.title = '',
    this.messages = const [],
    this.loading = false,
    this.loadError,
    this.notFound = false,
    this.pending,
    this.decisions = const {},
    this.deciding = const {},
  });

  bool get sending => pending != null && pending!.error == null;
  bool get isNew => conversationId == null;

  AssistantChatState copyWith({
    int? Function()? conversationId,
    String? title,
    List<AssistantMessage>? messages,
    bool? loading,
    String? Function()? loadError,
    bool? notFound,
    PendingTurn? Function()? pending,
    Map<int, AssistantActionStatus>? decisions,
    Map<int, bool>? deciding,
  }) =>
      AssistantChatState(
        conversationId:
            conversationId != null ? conversationId() : this.conversationId,
        title: title ?? this.title,
        messages: messages ?? this.messages,
        loading: loading ?? this.loading,
        loadError: loadError != null ? loadError() : this.loadError,
        notFound: notFound ?? this.notFound,
        pending: pending != null ? pending() : this.pending,
        decisions: decisions ?? this.decisions,
        deciding: deciding ?? this.deciding,
      );
}

class AssistantChatNotifier extends Notifier<AssistantChatState> {
  AssistantRepository get _repo => ref.read(assistantRepositoryProvider);

  @override
  AssistantChatState build() => const AssistantChatState();

  void newChat() => state = const AssistantChatState();

  Future<void> open(int id) async {
    state = AssistantChatState(conversationId: id, loading: true);
    await _load(id);
  }

  Future<void> reload() async {
    final id = state.conversationId;
    if (id == null) return;
    state = state.copyWith(loading: true, loadError: () => null);
    await _load(id);
  }

  Future<void> _load(int id, {bool silent = false}) async {
    final result = await _repo.getConversation(id);
    if (state.conversationId != id) return; // moved on meanwhile
    result.fold(
      (f) {
        if (silent) return;
        state = state.copyWith(
          loading: false,
          loadError: () => f.message,
          notFound: f.code == '404',
        );
      },
      (c) => state = state.copyWith(
        loading: false,
        loadError: () => null,
        title: c.title,
        messages: c.messages,
      ),
    );
  }

  /// Sends [text] (optionally with a just-uploaded CV). Returns when the
  /// reply (or the error) is in the state.
  Future<void> send(
    String text, {
    int? resumeId,
    String? attachmentName,
  }) async {
    final message = text.trim();
    if (message.isEmpty || state.sending) return;
    final target = state.conversationId;
    final turn = PendingTurn(
      text: message,
      resumeId: resumeId,
      attachmentName: attachmentName,
    );
    state = state.copyWith(pending: () => turn);

    final result = await _repo.send(
      message: message,
      conversationId: target,
      resumeId: resumeId,
    );
    // The user opened another chat while this one was thinking.
    if (state.conversationId != target) return;

    result.fold(
      (f) {
        // 403 = the plan no longer includes Nijo; 429 = out of messages:
        // re-read access to show why and the new counts.
        if (f.code == '403' || f.code == '429') {
          ref.invalidate(assistantAccessProvider);
        }
        state = state.copyWith(
          pending: () => turn.failed(
            f.message,
            retryable: !const {'400', '403', '429'}.contains(f.code),
          ),
        );
      },
      (r) {
        state = state.copyWith(
          conversationId: () => r.conversationId,
          title: r.title.isNotEmpty ? r.title : state.title,
          messages: [...state.messages, ...r.messages],
          pending: () => null,
        );
        ref.invalidate(assistantAccessProvider); // messages left
        ref.invalidate(assistantConversationsProvider);
      },
    );
  }

  Future<void> retry() async {
    final p = state.pending;
    if (p == null || p.error == null) return;
    state = state.copyWith(pending: () => null);
    await send(p.text, resumeId: p.resumeId, attachmentName: p.attachmentName);
  }

  void dismissError() => state = state.copyWith(pending: () => null);

  /// Confirm / cancel what Nijo proposed. Returns an error message, or null.
  Future<String?> decide(int actionId, {required bool confirm}) async {
    if (state.deciding.containsKey(actionId)) return null;
    final id = state.conversationId;
    state = state.copyWith(deciding: {...state.deciding, actionId: confirm});
    final result = await _repo.decide(actionId, confirm);
    final deciding = {...state.deciding}..remove(actionId);
    return result.fold(
      (f) {
        state = state.copyWith(deciding: deciding);
        return f.message;
      },
      (status) {
        state = state.copyWith(
          deciding: deciding,
          decisions: {...state.decisions, actionId: status},
        );
        // The server appends "Done: …" (and the apply result) to the chat.
        if (id != null) _load(id, silent: true);
        ref.invalidate(assistantAccessProvider);
        return null;
      },
    );
  }

  /// Removes a chat (archived server-side). Returns an error message, or null.
  Future<String?> delete(int id) async {
    final result = await _repo.deleteConversation(id);
    return result.fold((f) => f.message, (_) {
      if (state.conversationId == id) newChat();
      ref.invalidate(assistantConversationsProvider);
      return null;
    });
  }
}

final assistantChatProvider =
    NotifierProvider.autoDispose<AssistantChatNotifier, AssistantChatState>(
  AssistantChatNotifier.new,
);
