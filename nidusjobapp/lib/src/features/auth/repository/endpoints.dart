import 'package:nidusjob_mobile/src/const/endpoints.dart';

class AuthEndpoints {
  const AuthEndpoints._();
  static const _baseUrl = Endpoints.baseUrl;

  static const login = '$_baseUrl/auth/login/';
  static const register = '$_baseUrl/auth/register/';
  static const verifyOtp = '$_baseUrl/auth/verify-otp/';
  static const tokenRefresh = '$_baseUrl/auth/login/token/refresh/';
  static const logout = '$_baseUrl/auth/logout/';
  static const forgotPassword = '$_baseUrl/auth/forgot-password/';
  static const updatePassword = '$_baseUrl/auth/update-password/';
}
