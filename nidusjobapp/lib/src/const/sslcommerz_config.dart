import 'package:flutter_dotenv/flutter_dotenv.dart';

/// SSLCOMMERZ native-SDK config (Path A).
///
/// `store_id` and the `sandbox` flag are returned per-session by the backend's
/// `initiate` / `purchase` responses — only the store password lives on the
/// device. Set `SSLCOMMERZ_STORE_PASSWD` in `.env` (sandbox value from backend).
class SslcommerzConfig {
  SslcommerzConfig._();

  static String get storePasswd =>
      dotenv.env['SSLCOMMERZ_STORE_PASSWD'] ?? 'REPLACE_WITH_SANDBOX_STORE_PASSWD';
}
