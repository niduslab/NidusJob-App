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
    return result.fold((_) => [], (list) => list);
  }

  List<ResumeModel> get _current => state.asData?.value ?? [];

  Future<String?> upload(String filePath) async {
    final result = await _repo.uploadResume(filePath);
    final err = result.fold((f) => f.message, (_) => null);
    if (err != null) return err;
    await _refetch();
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
      (list) => state = AsyncData(list),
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

final resumeProvider =
    AsyncNotifierProvider<ResumeNotifier, List<ResumeModel>>(
  ResumeNotifier.new,
);
