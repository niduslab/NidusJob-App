import 'dart:async';
import 'package:nidusjob_mobile/src/services/analytics/meta_events.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:nidusjob_mobile/src/features/auth/model/account_options.dart';
import 'package:nidusjob_mobile/src/features/auth/model/user_model.dart';
import 'package:nidusjob_mobile/src/features/auth/repository/auth_repository.dart';
import 'package:nidusjob_mobile/src/features/auth/service/google_auth_service.dart';
import 'package:nidusjob_mobile/src/features/auth/service/linkedin_auth_service.dart';
import 'package:nidusjob_mobile/src/network/dio_provider.dart';
import 'package:nidusjob_mobile/src/network/types.dart';
import 'package:nidusjob_mobile/src/services/fcm/fcm_service.dart';
import 'package:nidusjob_mobile/src/utils/auth_cleanup.dart';
import 'package:nidusjob_mobile/src/utils/local_errors.dart';
import 'package:shared_preferences/shared_preferences.dart';

const _kUserKey = 'cached_user';

class AuthNotifier extends AsyncNotifier<UserModel?> {
  late AuthRepository _repo;

  @override
  Future<UserModel?> build() async {
    _repo = AuthRepository(
      dio: ref.read(dioProvider),
      cookieJar: ref.read(cookieJarProvider),
    );
    return _loadCached();
  }

  Future<UserModel?> _loadCached() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_kUserKey);
    if (raw == null) return null;
    try {
      return UserModel.decode(raw);
    } catch (_) {
      return null;
    }
  }

  Future<void> _persist(UserModel? user) async {
    final prefs = await SharedPreferences.getInstance();
    if (user == null) {
      await prefs.remove(_kUserKey);
    } else {
      await prefs.setString(_kUserKey, user.encode());
    }
  }

  /// Returns null on success, or an error message string.
  /// [code] is 'EMAIL_NOT_VERIFIED' when the email needs verification, or
  /// 'ACCOUNT_DEACTIVATED' (with [reactivationToken]) when the owner
  /// deactivated the account — the view offers to reactivate it.
  Future<({String? error, String? code, String? reactivationToken})> login({
    required String email,
    required String password,
  }) async {
    state = const AsyncLoading();
    final result = await _repo.login(email: email, password: password);
    return result.fold(
      (failure) {
        state = const AsyncData(null);
        return (
          error: failure.message,
          code: failure.code,
          reactivationToken: failure.data is String ? failure.data as String : null,
        );
      },
      (user) async {
        if (user.userType == 'employer') {
          return (
            error: LocalErrors.employerNotSupported,
            code: null,
            reactivationToken: null,
          );
        }
        await _persist(user);
        // Fresh session: drop anything cached for the previous account or
        // from a fetch that ran before sign-in.
        invalidateAllUserProviders(ref);
        state = AsyncData(user);
        FcmService.reRegisterToken(ref.read(dioProvider));
        unawaited(MetaEvents.login());
        return (error: null, code: null, reactivationToken: null);
      },
    );
  }

  Future<void>? _logoutInFlight;

  Future<String?> logout() async {
    // Several failing requests can each ask for a logout at once (401 →
    // refresh fails); run it once so a late one can't undo a new sign-in.
    await (_logoutInFlight ??=
        _logout().whenComplete(() => _logoutInFlight = null));
    return null;
  }

  Future<void> _logout() async {
    state = const AsyncLoading();
    try {
      // Before the session is cleared — the unregister call needs auth.
      await FcmService.unregister(ref.read(dioProvider));
      await _repo.logout();
      await GoogleAuthService.signOut();
      await _persist(null);
      // Clear all cached user data before auth state goes null so the next
      // user never sees the previous user's data.
      invalidateAllUserProviders(ref);
    } finally {
      // Never leave auth in loading: the router waits on it.
      state = const AsyncData(null);
    }
  }

  /// Deletes the account on the server, then clears the local session like
  /// logout. Returns null on success, or an error message (still signed in).
  Future<String?> deleteAccount(AccountConfirm confirm) =>
      _closeAccount(() => _repo.deleteAccount(confirm));

  /// Deactivates the account (a break; signing in again offers Reactivate),
  /// then clears the local session. Returns null or an error message.
  Future<String?> deactivateAccount(AccountConfirm confirm) =>
      _closeAccount(() => _repo.deactivateAccount(confirm));

  Future<String?> _closeAccount(FutureEither<void> Function() call) async {
    // The server drops the account's devices; the unregister below still
    // deletes this phone's local token so it gets nothing more.
    final dio = ref.read(dioProvider);
    final result = await call();
    return result.fold(
      (failure) => failure.message,
      (_) async {
        await FcmService.unregister(dio);
        await GoogleAuthService.signOut();
        await _persist(null);
        invalidateAllUserProviders(ref);
        state = const AsyncData(null);
        return null;
      },
    );
  }

  /// Turns a deactivated account back on with the token from the login
  /// answer, then signs in. Returns null on success, or an error message.
  Future<String?> reactivateAndLogin({
    required String token,
    required String email,
    required String password,
  }) async {
    final result = await _repo.reactivateAccount(token);
    return result.fold(
      (failure) async => failure.message,
      (_) async => (await login(email: email, password: password)).error,
    );
  }

  /// Triggers native Google account picker, exchanges the serverAuthCode with
  /// the backend, and sets auth state on success.
  /// Returns null on success or cancel, error message string on failure.
  Future<String?> loginWithGoogle() async {
    final result = await GoogleAuthService.signIn();
    if (result.cancelled) return null;
    if (result.error != null) return result.error;

    state = const AsyncLoading();
    final authResult = await _repo.socialLogin(code: result.code!);
    return authResult.fold(
      (failure) {
        state = const AsyncData(null);
        return failure.message;
      },
      (user) async {
        if (user.userType == 'employer') {
          state = const AsyncData(null);
          return LocalErrors.employerNotSupported;
        }
        await _persist(user);
        // Fresh session: drop anything cached for the previous account or
        // from a fetch that ran before sign-in.
        invalidateAllUserProviders(ref);
        state = AsyncData(user);
        FcmService.reRegisterToken(ref.read(dioProvider));
        unawaited(MetaEvents.login(method: 'google'));
        return null;
      },
    );
  }

  /// Triggers LinkedIn OAuth via a Custom Tab / ASWebAuthenticationSession,
  /// captures the code from the app deep link, exchanges it with the backend,
  /// and sets auth state on success.
  /// Returns null on success or cancel, error message string on failure.
  Future<String?> loginWithLinkedIn() async {
    final result = await LinkedInAuthService.signIn();
    if (result.cancelled) return null;
    if (result.error != null) return result.error;

    state = const AsyncLoading();
    final authResult = await _repo.socialLogin(
      code: result.code!,
      provider: 'linkedin',
    );
    return authResult.fold(
      (failure) {
        state = const AsyncData(null);
        return failure.message;
      },
      (user) async {
        if (user.userType == 'employer') {
          state = const AsyncData(null);
          return LocalErrors.employerNotSupported;
        }
        await _persist(user);
        // Fresh session: drop anything cached for the previous account or
        // from a fetch that ran before sign-in.
        invalidateAllUserProviders(ref);
        state = AsyncData(user);
        FcmService.reRegisterToken(ref.read(dioProvider));
        unawaited(MetaEvents.login(method: 'linkedin'));
        return null;
      },
    );
  }

  /// Returns null on success, or an error message.
  Future<String?> register({
    required String email,
    required String password,
    required String passwordConfirm,
    String? fullName,
    String? phoneNumber,
    String? referralCode,
  }) async {
    final result = await _repo.register(
      email: email,
      password: password,
      passwordConfirm: passwordConfirm,
      fullName: fullName,
      phoneNumber: phoneNumber,
      referralCode: referralCode,
    );
    return result.fold((f) => f.message, (_) => null);
  }

  /// Returns null on success, or an error message.
  /// On success for password_reset purpose, the response data contains reset_token.
  Future<({String? error, Map<String, dynamic>? data})> verifyOtp({
    required String email,
    required String otp,
    required String purpose,
  }) async {
    final result = await _repo.verifyOtp(
      email: email,
      otp: otp,
      purpose: purpose,
    );
    return result.fold(
      (f) => (error: f.message, data: null),
      (data) {
        if (purpose == 'registration') unawaited(MetaEvents.signUpCompleted());
        return (error: null, data: data);
      },
    );
  }

  Future<String?> resendOtp({
    required String email,
    required String purpose,
  }) async {
    final result = await _repo.resendOtp(email: email, purpose: purpose);
    return result.fold((f) => f.message, (_) => null);
  }

  Future<String?> forgotPassword({required String email}) async {
    final result = await _repo.forgotPassword(email: email);
    return result.fold((f) => f.message, (_) => null);
  }

  Future<String?> resetPassword({
    required String email,
    required String resetToken,
    required String newPassword,
    required String newPasswordConfirm,
  }) async {
    final result = await _repo.resetPassword(
      email: email,
      resetToken: resetToken,
      newPassword: newPassword,
      newPasswordConfirm: newPasswordConfirm,
    );
    return result.fold((f) => f.message, (_) => null);
  }

  /// Updates full name / phone number on the User model (account-level,
  /// not the jobseeker profile). Returns null on success, error message on failure.
  Future<String?> updateAccountInfo({
    String? fullName,
    String? phoneNumber,
  }) async {
    final result = await _repo.updateProfile(
      fullName: fullName,
      phoneNumber: phoneNumber,
    );
    return result.fold(
      (f) => f.message,
      (user) async {
        await _persist(user);
        // Fresh session: drop anything cached for the previous account or
        // from a fetch that ran before sign-in.
        invalidateAllUserProviders(ref);
        state = AsyncData(user);
        return null;
      },
    );
  }

  Future<String?> changePassword({
    required String oldPassword,
    required String newPassword,
    required String newPasswordConfirm,
  }) async {
    final result = await _repo.changePassword(
      oldPassword: oldPassword,
      newPassword: newPassword,
      newPasswordConfirm: newPasswordConfirm,
    );
    return result.fold((f) => f.message, (_) => null);
  }
}

final authProvider = AsyncNotifierProvider<AuthNotifier, UserModel?>(
  AuthNotifier.new,
);
