import 'package:nidusjob_mobile/src/const/endpoints.dart';

class AuthEndpoints {
  const AuthEndpoints._();
  static const _baseUrl = Endpoints.baseUrl;

  static const login = '$_baseUrl/auth/login';
  static const register = '$_baseUrl/auth/signup';
}
