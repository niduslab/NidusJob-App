import 'package:flutter/services.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:google_sign_in/google_sign_in.dart';

/// Isolates the google_sign_in dependency.
/// Returns a [GoogleSignInResult] so callers never import google_sign_in directly.
class GoogleAuthService {
  GoogleAuthService._();

  static GoogleSignIn? _instance;

  static GoogleSignIn _signIn() {
    return _instance ??= GoogleSignIn(
      serverClientId: dotenv.env['GOOGLE_WEB_CLIENT_ID'],
      scopes: ['email', 'profile'],
    );
  }

  /// Launches the native Google account picker.
  ///
  /// Returns `(code: null, error: null)` when the user cancels.
  /// Returns `(code: <serverAuthCode>, error: null)` on success.
  /// Returns `(code: null, error: <message>)` on failure.
  static Future<GoogleSignInResult> signIn() async {
    try {
      final account = await _signIn().signIn();
      if (account == null) {
        return const GoogleSignInResult(code: null, error: null);
      }
      final code = account.serverAuthCode;
      if (code == null) {
        return const GoogleSignInResult(
          code: null,
          error:
              'Could not get authorization code from Google. Make sure GOOGLE_WEB_CLIENT_ID is set and the Android OAuth client is registered in Google Console.',
        );
      }
      return GoogleSignInResult(code: code, error: null);
    } on PlatformException catch (e) {
      if (e.code == 'sign_in_canceled') {
        return const GoogleSignInResult(code: null, error: null);
      }
      return GoogleSignInResult(
        code: null,
        error: 'Google sign-in failed: ${e.message}',
      );
    } catch (_) {
      return const GoogleSignInResult(
        code: null,
        error: 'Google sign-in failed. Please try again.',
      );
    }
  }

  /// Clears the cached Google account (call on logout).
  static Future<void> signOut() async {
    try {
      await _signIn().disconnect();
    } catch (_) {}
  }
}

class GoogleSignInResult {
  final String? code;
  final String? error;

  const GoogleSignInResult({required this.code, required this.error});

  bool get cancelled => code == null && error == null;
}
