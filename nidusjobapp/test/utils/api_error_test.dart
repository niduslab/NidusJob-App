import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nidusjob_mobile/src/utils/api_error.dart';
import 'package:nidusjob_mobile/src/utils/local_errors.dart';

DioException _err(int status, Map<String, dynamic> data) {
  final req = RequestOptions(path: '/x');
  return DioException(
    requestOptions: req,
    type: DioExceptionType.badResponse,
    response: Response(requestOptions: req, statusCode: status, data: data),
  );
}

void main() {
  group('ApiError.message', () {
    test('validation error wrapped in 500 shows only the field message', () {
      // Real shape returned by DELETE /auth/profile/ with a wrong password.
      final e = _err(500, {
        'title': 'Internal Server Error',
        'status': 500,
        'detail':
            "{'password': [ErrorDetail(string='Incorrect password.', code='invalid')]}",
      });
      expect(ApiError.message(e), 'Incorrect password.');
    });

    test('plain detail is still combined with title', () {
      final e = _err(403, {
        'title': 'Forbidden',
        'detail': 'You do not have permission.',
      });
      expect(ApiError.message(e), 'Forbidden: You do not have permission.');
    });

    test('field errors map wins over title/detail', () {
      final e = _err(400, {
        'title': 'Validation Failed',
        'errors': {
          'email': ['No account found with this email address.'],
        },
      });
      expect(ApiError.message(e), 'No account found with this email address.');
    });

    test('field errors only inside _legacy.error are found', () {
      final e = _err(400, {
        'title': 'Validation Error',
        'detail': 'Validation failed. Please check the errors below.',
        '_legacy': {
          'success': false,
          'error': {
            'message': 'Validation failed. Please check the errors below.',
            'details': {
              'professional_summary': ['This field may not be blank.'],
            },
          },
        },
      });
      expect(ApiError.message(e), 'This field may not be blank.');
    });

    test('raw 500 detail (DB error) is replaced by a friendly message', () {
      // Real shape from DELETE /auth/profile/ when the user has certifications.
      final e = _err(500, {
        'title': 'Internal Server Error',
        'detail': 'update or delete on table "users" violates foreign key '
            'constraint ... Key (email)=(someone@example.com) is still '
            'referenced from table "certifications".',
      });
      expect(ApiError.message(e), LocalErrors.serverError);
    });

    test('unparseable repr on 500 also gets the friendly message', () {
      final e = _err(500, {
        'title': 'Internal Server Error',
        'detail': '{weird}',
      });
      expect(ApiError.message(e), LocalErrors.serverError);
    });

    test('unparseable repr on 4xx falls back to title', () {
      final e = _err(400, {
        'title': 'Bad Request',
        'detail': '{weird}',
      });
      expect(ApiError.message(e), 'Bad Request');
    });
  });
}
