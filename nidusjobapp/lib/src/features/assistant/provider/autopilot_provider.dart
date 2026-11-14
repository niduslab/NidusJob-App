import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:nidusjob_mobile/src/features/assistant/model/assistant_models.dart';
import 'package:nidusjob_mobile/src/features/assistant/model/autopilot_models.dart';
import 'package:nidusjob_mobile/src/features/assistant/provider/assistant_provider.dart';
import 'package:nidusjob_mobile/src/features/jobs/repository/job_repository.dart';
import 'package:nidusjob_mobile/src/network/dio_provider.dart';

// ── The autopilot rule ───────────────────────────────────────────────────────

/// Live autopilot state. Kept alive (Nijo header, chat card, Autopilot
/// screen share it); cleared on logout.
class AutoApplyNotifier extends AsyncNotifier<AutoApplyData> {
  @override
  Future<AutoApplyData> build() async {
    final result = await ref.read(assistantRepositoryProvider).getAutoApply();
    return result.fold((f) => throw f.message, (s) => s);
  }

  Future<void> reload() async {
    final result = await ref.read(assistantRepositoryProvider).getAutoApply();
    if (!ref.mounted) return;
    result.fold((_) {}, (s) => state = AsyncData(s));
  }

  /// One change (`min_match`, focus, pace, `pause_today`, `enabled: false`).
  /// Returns null on success, or an error message.
  Future<String?> change(Map<String, dynamic> change) async {
    final result =
        await ref.read(assistantRepositoryProvider).updateAutoApply(change);
    if (!ref.mounted) return null;
    return result.fold((f) => f.message, (s) {
      state = AsyncData(s);
      ref.invalidate(heldJobsProvider);
      return null;
    });
  }

  Future<String?> setMinMatch(int v) => change({'min_match': v});
  Future<String?> setFocus(List<String> titles, List<String> categories) =>
      change({'titles': titles, 'categories': categories});

  /// [dailyLimit] 0 = NidusJob's maximum; [runForDays] 0 = until stopped.
  Future<String?> setPace({int? dailyLimit, int? runForDays}) => change({
        'daily_limit': ?dailyLimit,
        'run_for_days': ?runForDays,
      });
  Future<String?> pauseToday(bool on) => change({'pause_today': on});
  Future<String?> stop() => change({'enabled': false});
}

final autoApplyProvider =
    AsyncNotifierProvider<AutoApplyNotifier, AutoApplyData>(
        AutoApplyNotifier.new);

// ── Held jobs ────────────────────────────────────────────────────────────────

class HeldJobsNotifier extends AsyncNotifier<HeldJobsSummary> {
  @override
  Future<HeldJobsSummary> build() async {
    final result = await ref.read(assistantRepositoryProvider).getHeldJobs();
    return result.fold((f) => throw f.message, (s) => s);
  }

  /// Applies with these answers. Returns what was sent, or an error.
  Future<({ApplyAppliedItem? applied, String? error})> answer(
    int holdId,
    List<({int questionId, Object answer})> answers,
  ) async {
    final result = await ref
        .read(assistantRepositoryProvider)
        .answerHeldJob(holdId, answers);
    if (!ref.mounted) {
      return result.fold((f) => (applied: null, error: f.message),
          (a) => (applied: a, error: null));
    }
    return result.fold(
      (f) => (applied: null, error: f.message),
      (applied) {
        _drop(holdId);
        ref.read(autoApplyProvider.notifier).reload();
        return (applied: applied, error: null);
      },
    );
  }

  /// "Skip this job". Returns null on success, or an error.
  Future<String?> dismiss(int holdId) async {
    final result =
        await ref.read(assistantRepositoryProvider).dismissHeldJob(holdId);
    if (!ref.mounted) return result.fold((f) => f.message, (_) => null);
    return result.fold((f) => f.message, (_) {
      _drop(holdId);
      return null;
    });
  }

  void _drop(int holdId) {
    final s = state.value;
    if (s == null) return;
    final items = s.items.where((i) => i.holdId != holdId).toList();
    state = AsyncData(HeldJobsSummary(
      count: items.length,
      conversationId: s.conversationId,
      items: items,
    ));
  }
}

final heldJobsProvider =
    AsyncNotifierProvider<HeldJobsNotifier, HeldJobsSummary>(
        HeldJobsNotifier.new);

// ── Job categories (autopilot's job focus) ───────────────────────────────────

/// `GET /jobs/categories/` as (slug, name), most open jobs first.
final jobCategoryOptionsProvider =
    FutureProvider.autoDispose<List<({String slug, String name})>>((ref) async {
  final result =
      await JobRepository(dio: ref.watch(dioProvider)).getCategories();
  return result.fold((f) => throw f.message, (list) {
    final seen = <String>{};
    return [
      for (final c in list)
        if (c['slug'] is String &&
            c['name'] is String &&
            (c['name'] as String).trim().isNotEmpty &&
            seen.add(c['slug'] as String))
          (slug: c['slug'] as String, name: _label(c['name'] as String)),
    ];
  });
});

/// "it_software" / "human resources" → "It software" / "Human resources".
String _label(String raw) {
  final s = raw.replaceAll('_', ' ').trim();
  if (s.isEmpty) return s;
  // Keep names that already have capitals ("IT Software", "HR").
  if (s != s.toLowerCase()) return s;
  return '${s[0].toUpperCase()}${s.substring(1)}';
}
