import 'package:nidusjob_mobile/src/const/endpoints.dart';

class AppVersionEndpoints {
  const AppVersionEndpoints._();

  static String get check => '${Endpoints.baseUrl}/app-version/check/';
}
