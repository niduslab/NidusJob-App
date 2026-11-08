import 'package:cookie_jar/cookie_jar.dart';
import 'package:dio/dio.dart';
import 'package:fpdart/fpdart.dart';
import 'package:nidusjob_mobile/src/features/auth/model/user_model.dart';
import 'package:nidusjob_mobile/src/features/auth/repository/endpoints.dart';
import 'package:nidusjob_mobile/src/model/failure.dart';
import 'package:nidusjob_mobile/src/network/types.dart';
import 'package:nidusjob_mobile/src/utils/api_error.dart';
import 'package:nidusjob_mobile/src/utils/device_id.dart';
import 'package:nidusjob_mobile/src/utils/local_errors.dart';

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
    String? fullName,
    String? phoneNumber,
    String? referralCode,
  }) async {
    try {
      final body = <String, dynamic>{
        'email': email,
        'password': password,
        'password_confirm': passwordConfirm,
        'user_type': 'job_seeker',
        'full_name': ?fullName,
        'phone_number': ?phoneNumber,
        // Same field the web sends from ?referral= links.
        'referral_code': ?referralCode,
      };
      final res = await _dio.post(AuthEndpoints.register, data: body);
      return right(res.data as Map<String, dynamic>);
    } on DioException catch (e, st) {
      return left(Failure(message: ApiError.message(e), code: ApiError.code(e), stackTrace: st));
    } catch (e, st) {
      return left(Failure(message: LocalErrors.unexpected, stackTrace: st));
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
      return left(Failure(message: ApiError.message(e), stackTrace: st));
    } catch (e, st) {
      return left(Failure(message: LocalErrors.unexpected, stackTrace: st));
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
        // Like web: lets admin login tracking tell devices apart.
        'device_id': ?await getDeviceId(),
      });
      final user = UserModel.fromJson(res.data['user'] as Map<String, dynamic>);
      return right(user);
    } on DioException catch (e, st) {
      return left(Failure(message: ApiError.message(e), code: ApiError.code(e), stackTrace: st));
    } catch (e, st) {
      return left(Failure(message: LocalErrors.unexpected, stackTrace: st));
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
      return left(Failure(message: ApiError.message(e), stackTrace: st));
    } catch (e, st) {
      await _cookieJar.deleteAll();
      return left(Failure(message: LocalErrors.unexpected, stackTrace: st));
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
      return left(Failure(message: ApiError.message(e), stackTrace: st));
    } catch (e, st) {
      return left(Failure(message: LocalErrors.unexpected, stackTrace: st));
    }
  }

  FutureEither<void> resendOtp({
    required String email,
    required String purpose,
  }) async {
    try {
      await _dio.post(AuthEndpoints.resendOtp, data: {
        'email': email,
        'purpose': purpose,
      });
      return right(null);
    } on DioException catch (e, st) {
      return left(Failure(message: ApiError.message(e), stackTrace: st));
    } catch (e, st) {
      return left(Failure(message: LocalErrors.unexpected, stackTrace: st));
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
      return left(Failure(message: ApiError.message(e), stackTrace: st));
    } catch (e, st) {
      return left(Failure(message: LocalErrors.unexpected, stackTrace: st));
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
      return left(Failure(message: ApiError.message(e), stackTrace: st));
    } catch (e, st) {
      return left(Failure(message: LocalErrors.unexpected, stackTrace: st));
    }
  }

  /// Exchanges a Google serverAuthCode (or LinkedIn code) for a session.
  /// Mirrors the web's POST /auth/social/{provider}/exchange-token/ call.
  FutureEither<UserModel> socialLogin({
    required String code,
    String provider = 'google',
    String state = 'job_seeker',
  }) async {
    try {
      final res = await _dio.post(
        AuthEndpoints.socialExchangeToken(provider),
        data: {'code': code, 'state': state, 'is_mobile': true},
      );
      final user = UserModel.fromJson(
        res.data['data']['user'] as Map<String, dynamic>,
      );
      return right(user);
    } on DioException catch (e, st) {
      return left(
        Failure(message: ApiError.message(e), code: ApiError.code(e), stackTrace: st),
      );
    } catch (e, st) {
      return left(Failure(message: LocalErrors.unexpected, stackTrace: st));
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
      return left(Failure(message: ApiError.message(e), stackTrace: st));
    } catch (e, st) {
      return left(Failure(message: LocalErrors.unexpected, stackTrace: st));
    }
  }

  /// Updates account-level fields (full name / phone number) on the User
  /// model itself. Distinct from the jobseeker profile endpoint, which has
  /// no `full_name`/`phone_number` fields and silently ignores them.
  FutureEither<UserModel> updateProfile({
    String? fullName,
    String? phoneNumber,
  }) async {
    try {
      final res = await _dio.patch(AuthEndpoints.updateProfile, data: {
        'full_name': ?fullName,
        'phone_number': ?phoneNumber,
      });
      final data = (res.data['data'] ?? res.data) as Map<String, dynamic>;
      return right(UserModel.fromJson(data));
    } on DioException catch (e, st) {
      return left(Failure(message: ApiError.message(e), code: ApiError.code(e), stackTrace: st));
    } catch (e, st) {
      return left(Failure(message: LocalErrors.unexpected, stackTrace: st));
    }
  }

  /// Permanently deletes the signed-in user's account (Play Store requirement).
  /// Cookies are cleared only on success — on failure the user stays signed in.
  FutureEither<void> deleteAccount({required String password}) async {
    try {
      await _dio.delete(AuthEndpoints.deleteAccount, data: {
        'password': password,
        'confirm_deletion': true,
      });
      await _cookieJar.deleteAll();
      return right(null);
    } on DioException catch (e, st) {
      return left(Failure(message: ApiError.message(e), code: ApiError.code(e), stackTrace: st));
    } catch (e, st) {
      return left(Failure(message: LocalErrors.unexpected, stackTrace: st));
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

}
