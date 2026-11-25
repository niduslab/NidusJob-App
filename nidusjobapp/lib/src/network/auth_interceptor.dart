import 'dart:async';

import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:nidusjob_mobile/src/features/auth/provider/auth_provider.dart';
import 'package:nidusjob_mobile/src/features/auth/repository/auth_repository.dart';
import 'package:nidusjob_mobile/src/network/dio_provider.dart';

class AuthInterceptor extends Interceptor {
  final Dio _dio;
  final ProviderContainer _container;
  Completer<bool>? _refreshCompleter;

  AuthInterceptor({required Dio dio, required ProviderContainer container})
      : _dio = dio,
        _container = container;

  @override
  void onError(DioException err, ErrorInterceptorHandler handler) async {
    if (!_isAuthError(err) || _isRefreshEndpoint(err)) {
      return handler.next(err);
    }

    // Prevent infinite loop: if this request was already retried, give up.
    if (err.requestOptions.extra['_retried'] == true) {
      return handler.next(err);
    }

    // Another refresh is already in flight — wait for it, then retry or fail.
    if (_refreshCompleter != null) {
      final success = await _refreshCompleter!.future;
      if (success) {
        try {
          final retryOptions = err.requestOptions..extra['_retried'] = true;
          return handler.resolve(await _dio.fetch(retryOptions));
        } on DioException catch (retryErr) {
          return handler.next(retryErr);
        }
      }
      return handler.next(err);
    }

    // First failing request — own the refresh attempt.
    _refreshCompleter = Completer<bool>();
    final repo = AuthRepository(
      dio: _container.read(dioProvider),
      cookieJar: _container.read(cookieJarProvider),
    );
    final result = await repo.refreshAccessToken();

    await result.fold(
      (_) async {
        // Refresh failed — force logout and let the error propagate.
        _refreshCompleter!.complete(false);
        _refreshCompleter = null;
        await _container.read(authProvider.notifier).logout();
        handler.next(err);
      },
      (_) async {
        // Refresh succeeded — retry the original request transparently.
        _refreshCompleter!.complete(true);
        _refreshCompleter = null;
        try {
          final retryOptions = err.requestOptions
            ..extra['_retried'] = true;
          handler.resolve(await _dio.fetch(retryOptions));
        } on DioException catch (retryErr) {
          handler.next(retryErr);
        }
      },
    );
  }

  bool _isAuthError(DioException err) {
    final status = err.response?.statusCode;
    final detail = (err.response?.data?['detail'] as String?) ?? '';
    return status == 401 ||
        (status == 500 &&
            detail.contains('Authentication credentials were not provided'));
  }

  // Calls made by logout itself: a 401 here must not start another logout.
  bool _isRefreshEndpoint(DioException err) =>
      err.requestOptions.path.contains('/auth/login/token/refresh/') ||
      err.requestOptions.path.contains('/auth/logout/') ||
      err.requestOptions.path.contains('/push/devices/unregister/');
}
