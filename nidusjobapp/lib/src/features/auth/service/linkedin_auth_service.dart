import 'package:flutter/services.dart';
import 'package:flutter_web_auth_2/flutter_web_auth_2.dart';
import 'package:nidusjob_mobile/src/const/endpoints.dart';

/// Isolates the flutter_web_auth_2 dependency for LinkedIn sign-in.
///
/// LinkedIn has no native mobile SDK — the flow opens LinkedIn's authorization
/// page in a Custom Tab (Android) / ASWebAuthenticationSession (iOS) via the
/// backend redirect endpoint, then captures the code from a deep link back to
/// the app (`nidusjob://linkedin-callback?code=...`).
class LinkedInAuthService {
  LinkedInAuthService._();

  static const _callbackScheme = 'nidusjob';

  /// Launches LinkedIn sign-in through the backend redirect endpoint and
  /// waits for the deep-link callback carrying the authorization code.
  ///
  /// Returns `(code: null, error: null)` when the user cancels.
  /// Returns `(code: <code>, error: null)` on success.
  /// Returns `(code: null, error: <message>)` on failure.
  static Future<LinkedInSignInResult> signIn() async {
    try {
      // ':mobile' suffix tells the backend callback to 302 to the app deep
      // link instead of the web frontend callback.
      final authUrl =
          '${Endpoints.baseUrl}/auth/social/linkedin/?state=job_seeker:mobile';

      final callback = await FlutterWebAuth2.authenticate(
        url: authUrl,
        callbackUrlScheme: _callbackScheme,
      );

      final uri = Uri.parse(callback);
      final error = uri.queryParameters['error'];
      if (error != null) {
        return LinkedInSignInResult(code: null, error: _friendlyError(error));
      }

      final code = uri.queryParameters['code'];
      if (code == null || code.isEmpty) {
        return const LinkedInSignInResult(
          code: null,
          error: 'LinkedIn sign-in failed. Please try again.',
        );
      }

      return LinkedInSignInResult(code: code, error: null);
    } on PlatformException catch (e) {
      // Raised when the user dismisses the Custom Tab / auth session.
      if (e.code == 'CANCELED' || e.code == 'user_cancelled') {
        return const LinkedInSignInResult(code: null, error: null);
      }
      return LinkedInSignInResult(
        code: null,
        error: 'LinkedIn sign-in failed: ${e.message ?? e.code}',
      );
    } catch (_) {
      return const LinkedInSignInResult(
        code: null,
        error: 'LinkedIn sign-in failed. Please try again.',
      );
    }
  }

  static String _friendlyError(String code) {
    switch (code) {
      case 'CODE_MISSING':
        return 'LinkedIn did not return an authorization code.';
      case 'LINKEDIN_AUTH_FAILED':
        return 'LinkedIn sign-in was cancelled or failed.';
      default:
        return 'LinkedIn sign-in failed. Please try again.';
    }
  }
}

class LinkedInSignInResult {
  final String? code;
  final String? error;

  const LinkedInSignInResult({required this.code, required this.error});

  bool get cancelled => code == null && error == null;
}
