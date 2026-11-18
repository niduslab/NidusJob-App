import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:nidusjob_mobile/src/features/assistant/model/nijo_extras_models.dart';
import 'package:nidusjob_mobile/src/features/assistant/provider/assistant_provider.dart';
import 'package:nidusjob_mobile/src/network/types.dart';

// ── Search & pins (chat history sheet) ───────────────────────────────────────

/// Pinned answers.
final assistantPinsProvider =
    FutureProvider.autoDispose<List<AssistantMessageRef>>((ref) async {
  final result = await ref.watch(assistantRepositoryProvider).getPins();
  return result.fold((f) => throw f.message, (l) => l);
});

/// What was said, across the user's chats (2+ characters).
final assistantSearchProvider = FutureProvider.autoDispose
    .family<List<AssistantMessageRef>, String>((ref, q) async {
  final result = await ref.watch(assistantRepositoryProvider).searchMessages(q);
  return result.fold((f) => throw f.message, (l) => l);
});

// ── What Nijo remembers ──────────────────────────────────────────────────────

class MemoriesNotifier extends AsyncNotifier<NijoMemories> {
  @override
  Future<NijoMemories> build() async {
    final result = await ref.read(assistantRepositoryProvider).getMemories();
    return result.fold((f) => throw f.message, (m) => m);
  }

  /// Returns null on success, or an error message.
  Future<String?> _apply(FutureEither<NijoMemories> Function() call) async {
    final result = await call();
    if (!ref.mounted) return null;
    return result.fold((f) => f.message, (m) {
      state = AsyncData(m);
      return null;
    });
  }

  Future<String?> add(String text) =>
      _apply(() => ref.read(assistantRepositoryProvider).addMemory(text));
  Future<String?> remove(int id) =>
      _apply(() => ref.read(assistantRepositoryProvider).deleteMemory(id));
  Future<String?> forgetAll() =>
      _apply(() => ref.read(assistantRepositoryProvider).forgetAllMemories());
}

final memoriesProvider =
    AsyncNotifierProvider.autoDispose<MemoriesNotifier, NijoMemories>(
        MemoriesNotifier.new);

// ── Daily brief ──────────────────────────────────────────────────────────────

class BriefNotifier extends AsyncNotifier<BriefState> {
  @override
  Future<BriefState> build() async {
    final result = await ref.read(assistantRepositoryProvider).getBrief();
    return result.fold((f) => throw f.message, (b) => b);
  }

  /// Returns null on success, or an error message.
  Future<String?> change({bool? enabled, int? hour}) async {
    final result = await ref
        .read(assistantRepositoryProvider)
        .updateBrief(enabled: enabled, hour: hour);
    if (!ref.mounted) return null;
    return result.fold((f) => f.message, (b) {
      state = AsyncData(b);
      return null;
    });
  }
}

final briefProvider =
    AsyncNotifierProvider.autoDispose<BriefNotifier, BriefState>(BriefNotifier.new);

// ── Interview day ────────────────────────────────────────────────────────────

/// Today's (or the next) interview; null when none is coming up.
final interviewDayProvider =
    FutureProvider.autoDispose<InterviewDay?>((ref) async {
  final result = await ref.watch(assistantRepositoryProvider).getInterviewDay();
  return result.fold((f) => throw f.message, (d) => d);
});

// ── Nijo's journey ───────────────────────────────────────────────────────────

/// Nijo's eight milestones with the user (Home card + celebrations).
class JourneyNotifier extends AsyncNotifier<NijoJourney> {
  @override
  Future<NijoJourney> build() async {
    final result = await ref.read(assistantRepositoryProvider).getJourney();
    return result.fold((f) => throw f.message, (j) => j);
  }

  /// Everything new counts as celebrated once the first one is shown (web:
  /// no queue of toasts).
  Future<void> markSeen() async {
    final j = state.value;
    if (j == null || j.fresh.isEmpty) return;
    state = AsyncData(j.withoutFresh());
    await ref.read(assistantRepositoryProvider).markJourneySeen(j.fresh);
  }
}

final journeyProvider =
    AsyncNotifierProvider<JourneyNotifier, NijoJourney>(JourneyNotifier.new);
