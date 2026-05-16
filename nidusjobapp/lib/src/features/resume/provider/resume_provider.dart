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
    return result.fold(
      (f) => f.message,
      (resume) {
        final list = [..._current.where((r) => r.slot != resume.slot), resume];
        list.sort((a, b) => a.slot.compareTo(b.slot));
        state = AsyncData(list);
        return null;
      },
    );
  }

  Future<String?> setPrimary(int resumeId) async {
    final result = await _repo.setPrimary(resumeId);
    return result.fold(
      (f) => f.message,
      (updated) {
        final list = _current
            .map((r) => r.id == updated.id
                ? updated
                : ResumeModel(
                    id: r.id,
                    slot: r.slot,
                    resumeFile: r.resumeFile,
                    originalFilename: r.originalFilename,
                    isPrimary: false,
                    createdAt: r.createdAt,
                    updatedAt: r.updatedAt,
                  ))
            .toList();
        state = AsyncData(list);
        return null;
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
}

final resumeProvider =
    AsyncNotifierProvider<ResumeNotifier, List<ResumeModel>>(
  ResumeNotifier.new,
);
