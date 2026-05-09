import 'package:flutter_dotenv/flutter_dotenv.dart';

class Endpoints {
  const Endpoints._();

  static String get baseUrl {
    final url = dotenv.env['API_BASE_URL'];
    if (url == null || url.isEmpty) {
      throw Exception(
        'Backend URL not configured! Add API_BASE_URL to .env file',
      );
    }
    return url;
  }
}
