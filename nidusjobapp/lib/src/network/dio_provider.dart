import 'package:cookie_jar/cookie_jar.dart';
import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

// Overridden in main() with real instances after async initialization.
final dioProvider = Provider<Dio>((ref) {
  throw UnimplementedError('dioProvider must be overridden in main()');
});

final cookieJarProvider = Provider<PersistCookieJar>((ref) {
  throw UnimplementedError('cookieJarProvider must be overridden in main()');
});
