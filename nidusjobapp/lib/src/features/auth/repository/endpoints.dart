import 'package:nidusjob_mobile/src/const/endpoints.dart';

class AuthEndpoints {
  const AuthEndpoints._();

  static String get login => '${Endpoints.baseUrl}/auth/login/';
  static String get register => '${Endpoints.baseUrl}/auth/register/';
  static String get verifyOtp => '${Endpoints.baseUrl}/auth/verify-otp/';
  static String get resendOtp => '${Endpoints.baseUrl}/auth/resend-otp/';
  static String get tokenRefresh => '${Endpoints.baseUrl}/auth/login/token/refresh/';
  static String get logout => '${Endpoints.baseUrl}/auth/logout/';
  static String get forgotPassword => '${Endpoints.baseUrl}/auth/forgot-password/';
  static String get updatePassword => '${Endpoints.baseUrl}/auth/update-password/';
  static String get updateProfile => '${Endpoints.baseUrl}/auth/profile/';
  // Same resource as updateProfile; DELETE removes the signed-in user's account.
  static String get deleteAccount => '${Endpoints.baseUrl}/auth/profile/';
  // GET = what the user may do (has_password, confirm words); POST = deactivate.
  static String get deactivateAccount =>
      '${Endpoints.baseUrl}/auth/account/deactivate/';
  // Public: the token comes with the login's ACCOUNT_DEACTIVATED answer.
  static String get reactivateAccount =>
      '${Endpoints.baseUrl}/auth/account/reactivate/';

  static String socialExchangeToken(String provider) =>
      '${Endpoints.baseUrl}/auth/social/$provider/exchange-token/';
}
