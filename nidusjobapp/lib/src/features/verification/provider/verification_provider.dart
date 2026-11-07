import 'package:file_picker/file_picker.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:nidusjob_mobile/src/features/dashboard/provider/dashboard_provider.dart';
import 'package:nidusjob_mobile/src/features/verification/model/verification_model.dart';
import 'package:nidusjob_mobile/src/features/verification/repository/verification_repository.dart';
import 'package:nidusjob_mobile/src/network/dio_provider.dart';
import 'package:nidusjob_mobile/src/network/types.dart';

class VerificationNotifier extends AsyncNotifier<VerificationModel> {
  late VerificationRepository _repo;

  @override
  Future<VerificationModel> build() async {
    _repo = VerificationRepository(dio: ref.read(dioProvider));
    final result = await _repo.get();
    return result.fold((f) => throw f.message, (v) => v);
  }

  Future<String?> updateSettings(Map<String, dynamic> fields) =>
      _apply(_repo.updateSettings(fields));

  Future<String?> upload(PlatformFile file, {String? docType, int? documentId}) =>
      _apply(_repo.upload(file, docType: docType, documentId: documentId));

  Future<String?> deleteDocument(int id) => _apply(_repo.deleteDocument(id));

  /// First submission, or resubmission after rejected / more-docs-requested.
  Future<String?> submit() {
    final current = state.asData?.value;
    return _apply(current != null && current.needsResubmit
        ? _repo.resubmit()
        : _repo.submit());
  }

  /// Every call returns the whole updated object — just swap it in.
  Future<String?> _apply(FutureEither<VerificationModel> call) async {
    final result = await call;
    return result.fold((f) => f.message, (v) {
      state = AsyncData(v);
      // Home "Next steps" shows the verification state too.
      ref.invalidate(dashboardInsightsProvider);
      return null;
    });
  }
}

final verificationProvider =
    AsyncNotifierProvider<VerificationNotifier, VerificationModel>(
  VerificationNotifier.new,
);
