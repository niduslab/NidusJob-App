import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:nidusjob_mobile/src/features/auth/model/user_model.dart';
import 'package:nidusjob_mobile/src/features/auth/repository/auth_repository.dart';
import 'package:nidusjob_mobile/src/features/auth/service/google_auth_service.dart';
import 'package:nidusjob_mobile/src/features/auth/service/linkedin_auth_service.dart';
import 'package:nidusjob_mobile/src/network/dio_provider.dart';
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
  /// Returns 'EMAIL_NOT_VERIFIED' code inside Failure when email needs verification.
  Future<({String? error, String? code})> login({
    required String email,
    required String password,
  }) async {
    state = const AsyncLoading();
    final result = await _repo.login(email: email, password: password);
    return result.fold(
      (failure) {
        state = const AsyncData(null);
        return (error: failure.message, code: failure.code);
      },
      (user) async {
        if (user.userType == 'employer') {
          return (error: LocalErrors.employerNotSupported, code: null);
        }
        await _persist(user);
        state = AsyncData(user);
        FcmService.reRegisterToken(ref.read(dioProvider));
        return (error: null, code: null);
      },
    );
  }

  Future<String?> logout() async {
    state = const AsyncLoading();
    // Before the session is cleared — the unregister call needs auth.
    await FcmService.unregister(ref.read(dioProvider));
    await _repo.logout();
    await GoogleAuthService.signOut();
    await _persist(null);
    // Clear all cached user data before auth state goes null so the next
    // user never sees the previous user's data.
    invalidateAllUserProviders(ref);
    state = const AsyncData(null);
    return null;
  }

  /// Deletes the account on the server, then clears local session like logout.
  /// Returns null on success, or an error message string (user stays signed in).
  Future<String?> deleteAccount({required String password}) async {
    final result = await _repo.deleteAccount(password: password);
    return result.fold(
      (failure) => failure.message,
      (_) async {
        // The server dropped the account (and its devices); still delete the
        // local token so this phone gets nothing more.
        await FcmService.unregister(ref.read(dioProvider));
        await GoogleAuthService.signOut();
        await _persist(null);
        invalidateAllUserProviders(ref);
        state = const AsyncData(null);
        return null;
      },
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
        state = AsyncData(user);
        FcmService.reRegisterToken(ref.read(dioProvider));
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
        state = AsyncData(user);
        FcmService.reRegisterToken(ref.read(dioProvider));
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
      (data) => (error: null, data: data),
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
