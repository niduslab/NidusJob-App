import 'package:nidusjob_mobile/src/network/types.dart';
import 'package:dio/dio.dart';

class NetworkRepository {
  // ignore: unused_field
  final Dio _dio;
  // ignore: unused_field
  final String _authToken;

  NetworkRepository({required Dio dio, required String authToken})
    : _dio = dio,
      _authToken = authToken;

  FutureEither<Response> getRequest({required String url}) async {
    throw UnimplementedError();
  }

  FutureEither<Response> postRequest({
    required String url,
    required Map<String, dynamic> body,
  }) async {
    throw UnimplementedError();
  }
}
