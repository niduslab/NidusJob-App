import 'package:cookie_jar/cookie_jar.dart';
import 'package:dio/dio.dart';
import 'package:fpdart/fpdart.dart';
import 'package:nidusjob_mobile/src/features/auth/model/user_model.dart';
import 'package:nidusjob_mobile/src/features/auth/repository/endpoints.dart';
import 'package:nidusjob_mobile/src/model/failure.dart';
import 'package:nidusjob_mobile/src/network/types.dart';

class AuthRepository {
  final Dio _dio;
  final PersistCookieJar _cookieJar;

  const AuthRepository({
    required Dio dio,
    required PersistCookieJar cookieJar,
  }) : _dio = dio,
       _cookieJar = cookieJar;

  FutureEither<Map<String, dynamic>> register({
    required String email,
    required String password,
    required String passwordConfirm,
    required String userType,
    String? companyName,
    String? fullName,
    String? phoneNumber,
  }) async {
    try {
      final body = <String, dynamic>{
        'email': email,
        'password': password,
        'password_confirm': passwordConfirm,
        'user_type': userType,
        if (companyName != null) 'company_name': companyName,
        if (fullName != null) 'full_name': fullName,
        if (phoneNumber != null) 'phone_number': phoneNumber,
      };
      final res = await _dio.post(AuthEndpoints.register, data: body);
      return right(res.data as Map<String, dynamic>);
    } on DioException catch (e, st) {
      return left(Failure(message: _extractMessage(e), code: _extractCode(e), stackTrace: st));
    } catch (e, st) {
      return left(Failure(message: e.toString(), stackTrace: st));
    }
  }

  FutureEither<Map<String, dynamic>> verifyOtp({
    required String email,
    required String otp,
    required String purpose,
  }) async {
    try {
      final res = await _dio.post(AuthEndpoints.verifyOtp, data: {
        'email': email,
        'otp': otp,
        'purpose': purpose,
      });
      return right(res.data as Map<String, dynamic>);
    } on DioException catch (e, st) {
      return left(Failure(message: _extractMessage(e), stackTrace: st));
    } catch (e, st) {
      return left(Failure(message: e.toString(), stackTrace: st));
    }
  }

  FutureEither<UserModel> login({
    required String email,
    required String password,
  }) async {
    try {
      final res = await _dio.post(AuthEndpoints.login, data: {
        'email': email,
        'password': password,
      });
      final user = UserModel.fromJson(res.data['user'] as Map<String, dynamic>);
      return right(user);
    } on DioException catch (e, st) {
      return left(Failure(message: _extractMessage(e), code: _extractCode(e), stackTrace: st));
    } catch (e, st) {
      return left(Failure(message: e.toString(), stackTrace: st));
    }
  }

  FutureEither<void> logout() async {
    try {
      final refresh = await _getRefreshToken();
      if (refresh != null) {
        await _dio.post(AuthEndpoints.logout, data: {'refresh': refresh});
      }
      await _cookieJar.deleteAll();
      return right(null);
    } on DioException catch (e, st) {
      // Clear cookies even on error so the user is de-authed locally.
      await _cookieJar.deleteAll();
      return left(Failure(message: _extractMessage(e), stackTrace: st));
    } catch (e, st) {
      await _cookieJar.deleteAll();
      return left(Failure(message: e.toString(), stackTrace: st));
    }
  }

  FutureEither<void> refreshAccessToken() async {
    try {
      final refresh = await _getRefreshToken();
      if (refresh == null) {
        return left(const Failure(message: 'No refresh token available'));
      }
      await _dio.post(AuthEndpoints.tokenRefresh, data: {'refresh': refresh});
      return right(null);
    } on DioException catch (e, st) {
      return left(Failure(message: _extractMessage(e), stackTrace: st));
    } catch (e, st) {
      return left(Failure(message: e.toString(), stackTrace: st));
    }
  }

  FutureEither<Map<String, dynamic>> forgotPassword({
    required String email,
  }) async {
    try {
      final res = await _dio.post(AuthEndpoints.forgotPassword, data: {
        'email': email,
      });
      return right(res.data as Map<String, dynamic>);
    } on DioException catch (e, st) {
      return left(Failure(message: _extractMessage(e), stackTrace: st));
    } catch (e, st) {
      return left(Failure(message: e.toString(), stackTrace: st));
    }
  }

  // Used in the forgot-password flow after OTP verification.
  FutureEither<void> resetPassword({
    required String email,
    required String resetToken,
    required String newPassword,
    required String newPasswordConfirm,
  }) async {
    try {
      await _dio.post(AuthEndpoints.updatePassword, data: {
        'email': email,
        'reset_token': resetToken,
        'new_password': newPassword,
        'new_password_confirm': newPasswordConfirm,
      });
      return right(null);
    } on DioException catch (e, st) {
      return left(Failure(message: _extractMessage(e), stackTrace: st));
    } catch (e, st) {
      return left(Failure(message: e.toString(), stackTrace: st));
    }
  }

  // Used for changing password while already authenticated.
  FutureEither<void> changePassword({
    required String oldPassword,
    required String newPassword,
    required String newPasswordConfirm,
  }) async {
    try {
      final access = await _getAccessToken();
      await _dio.post(
        AuthEndpoints.updatePassword,
        data: {
          'old_password': oldPassword,
          'new_password': newPassword,
          'new_password_confirm': newPasswordConfirm,
        },
        options: access != null
            ? Options(headers: {'Authorization': 'Bearer $access'})
            : null,
      );
      return right(null);
    } on DioException catch (e, st) {
      return left(Failure(message: _extractMessage(e), stackTrace: st));
    } catch (e, st) {
      return left(Failure(message: e.toString(), stackTrace: st));
    }
  }

  Future<String?> _getRefreshToken() => _getCookieValue('nidus_refresh');
  Future<String?> _getAccessToken() => _getCookieValue('nidus_access');

  Future<String?> _getCookieValue(String name) async {
    try {
      final cookies = await _cookieJar.loadForRequest(
        Uri.parse('https://backend.nidusjob.com'),
      );
      for (final c in cookies) {
        if (c.name == name) return c.value;
      }
      return null;
    } catch (_) {
      return null;
    }
  }

  String _extractMessage(DioException e) {
    final data = e.response?.data;
    if (data is Map<String, dynamic>) {
      if (data['detail'] is String) return data['detail'] as String;
      if (data['errors'] is Map) {
        final errors = data['errors'] as Map<String, dynamic>;
        for (final entry in errors.entries) {
          if (entry.key == 'EMAIL_NOT_VERIFIED') continue;
          if (entry.value is List && (entry.value as List).isNotEmpty) {
            return (entry.value as List).first.toString();
          }
        }
      }
      if (data['message'] is String) return data['message'] as String;
      final legacy = data['_legacy'];
      if (legacy is Map && legacy['message'] is String) {
        return legacy['message'] as String;
      }
    }
    return e.message ?? 'An unexpected error occurred';
  }

  String? _extractCode(DioException e) {
    final data = e.response?.data;
    if (data is Map<String, dynamic> && data['errors'] is Map) {
      final errors = data['errors'] as Map<String, dynamic>;
      if (errors.containsKey('EMAIL_NOT_VERIFIED')) return 'EMAIL_NOT_VERIFIED';
    }
    return null;
  }
}
