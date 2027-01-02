import 'dart:async';
import 'package:nidusjob_mobile/src/services/analytics/meta_events.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:nidusjob_mobile/src/features/resume/model/resume_model.dart';
import 'package:nidusjob_mobile/src/features/resume/repository/resume_repository.dart';
import 'package:nidusjob_mobile/src/network/dio_provider.dart';

class ResumeNotifier extends AsyncNotifier<List<ResumeModel>> {
  late ResumeRepository _repo;

  @override
  Future<List<ResumeModel>> build() async {
    _repo = ResumeRepository(dio: ref.read(dioProvider));
    final result = await _repo.getResumes();
    final list = result.fold((_) => <ResumeModel>[], (list) => list);
    _autoScan(list);
    return list;
  }

  List<ResumeModel> get _current => state.asData?.value ?? [];

  /// Like web: never-scored / old-version resumes are scored automatically.
  void _autoScan(List<ResumeModel> list) {
    for (final r in list.where((r) => r.needsAtsScan)) {
      Future.microtask(() => scanAts(r.id));
    }
  }

  /// Runs the ATS check for one resume. Returns null on success or an error.
  Future<String?> scanAts(int resumeId, {bool force = false}) async {
    final scanning = ref.read(atsScanningProvider.notifier);
    if (!scanning.start(resumeId)) return null; // already running
    final result = await _repo.checkAts(resumeId, force: force);
    scanning.stop(resumeId);
    return result.fold((f) => f.message, (updated) {
      state = AsyncData(
          _current.map((r) => r.id == resumeId ? updated : r).toList());
      return null;
    });
  }

  Future<String?> upload(String filePath) async {
    final result = await _repo.uploadResume(filePath);
    final err = result.fold((f) => f.message, (_) => null);
    if (err != null) return err;
    await _refetch();
    unawaited(MetaEvents.profileCompleted());
    return null;
  }

  Future<String?> setPrimary(int resumeId) async {
    final result = await _repo.setPrimary(resumeId);
    final err = result.fold((f) => f.message, (_) => null);
    if (err != null) return err;
    await _refetch();
    return null;
  }

  Future<void> _refetch() async {
    final result = await _repo.getResumes();
    result.fold(
      (_) {}, // action succeeded; ignore refetch errors
      (list) {
        state = AsyncData(list);
        _autoScan(list); // a fresh upload starts unscored
      },
    );
  }

  Future<String?> delete(int slot) async {
    final result = await _repo.deleteResume(slot);
    return result.fold(
      (f) => f.message,
      (_) {
        state = AsyncData(_current.where((r) => r.slot != slot).toList());
        return null;
      },
    );
  }

  Future<String?> updateTitle(int resumeId, String displayName) async {
    final result = await _repo.updateTitle(resumeId, displayName);
    return result.fold(
      (f) => f.message,
      (_) {
        state = AsyncData(_current
            .map((r) => r.id == resumeId ? r.copyWith(customTitle: displayName) : r)
            .toList());
        return null;
      },
    );
  }
}

/// Resume ids with an ATS check in flight.
class AtsScanningNotifier extends Notifier<Set<int>> {
  @override
  Set<int> build() => {};

  /// False if [id] is already being scanned.
  bool start(int id) {
    if (state.contains(id)) return false;
    state = {...state, id};
    return true;
  }

  void stop(int id) => state = {...state}..remove(id);
}

final atsScanningProvider =
    NotifierProvider<AtsScanningNotifier, Set<int>>(AtsScanningNotifier.new);

final resumeProvider =
    AsyncNotifierProvider<ResumeNotifier, List<ResumeModel>>(
  ResumeNotifier.new,
);
