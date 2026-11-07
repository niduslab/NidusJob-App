import 'package:dio/dio.dart';
import 'package:fpdart/fpdart.dart';
import 'package:nidusjob_mobile/src/features/interview_invitations/model/interview_invitation_model.dart';
import 'package:nidusjob_mobile/src/model/failure.dart';
import 'package:nidusjob_mobile/src/network/types.dart';
import 'package:nidusjob_mobile/src/utils/api_error.dart';
import 'package:nidusjob_mobile/src/utils/local_errors.dart';

import 'endpoints.dart';

/// Failure codes the slot picker reacts to.
const kSlotTaken = 'SLOT_TAKEN'; // 409 — someone else confirmed/held it
const kInvitationExpired = 'INVITATION_EXPIRED'; // 410

class InterviewInvitationRepository {
  final Dio _dio;

  const InterviewInvitationRepository({required Dio dio}) : _dio = dio;

  // GET /jobs/my-interview-invitations/ — plain list, not paginated.
  FutureEither<List<InvitationRow>> getMine() => _call(() async {
        final resp = await _dio.get(InterviewInvitationEndpoints.mine);
        final body = resp.data;
        final List<dynamic> raw;
        if (body is List) {
          raw = body;
        } else if (body is Map && (body['data'] ?? body['results']) is List) {
          raw = (body['data'] ?? body['results']) as List<dynamic>;
        } else {
          raw = const [];
        }
        return raw
            .cast<Map<String, dynamic>>()
            .map(InvitationRow.fromJson)
            .toList();
      });

  // GET /jobs/interview-invitations/{token}/
  FutureEither<InterviewInvitation> getByToken(String token) =>
      _call(() async {
        final resp =
            await _dio.get(InterviewInvitationEndpoints.detail(token));
        return InterviewInvitation.fromJson(_unwrap(resp.data));
      });

  /// Holds a slot for a few minutes so nobody else can take it.
  /// Returns the hold's remaining seconds.
  FutureEither<int> hold(String token, int slotId) => _call(() async {
        final resp = await _dio.post(
          InterviewInvitationEndpoints.hold(token),
          data: {'slot_id': slotId},
        );
        return (_unwrap(resp.data)['expires_in'] as num?)?.toInt() ?? 300;
      });

  FutureEither<void> release(String token, int slotId) => _call(() async {
        await _dio.post(
          InterviewInvitationEndpoints.release(token),
          data: {'slot_id': slotId},
        );
      });

  FutureEither<void> confirm(String token, int slotId) => _call(() async {
        await _dio.post(
          InterviewInvitationEndpoints.confirm(token),
          data: {'slot_id': slotId},
        );
      });

  FutureEither<void> decline(String token, String reason) => _call(() async {
        await _dio.post(
          InterviewInvitationEndpoints.decline(token),
          data: {'reason': reason},
        );
      });

  Map<String, dynamic> _unwrap(Object? body) {
    final map = body as Map<String, dynamic>;
    final data = map['data'];
    return data is Map<String, dynamic> && !map.containsKey('token')
        ? data
        : map;
  }

  Future<Either<Failure, T>> _call<T>(Future<T> Function() run) async {
    try {
      return right(await run());
    } on DioException catch (e, st) {
      final code = switch (e.response?.statusCode) {
        409 => kSlotTaken,
        410 => kInvitationExpired,
        _ => ApiError.code(e),
      };
      return left(
          Failure(message: ApiError.message(e), code: code, stackTrace: st));
    } catch (e, st) {
      return left(Failure(message: LocalErrors.unexpected, stackTrace: st));
    }
  }
}
