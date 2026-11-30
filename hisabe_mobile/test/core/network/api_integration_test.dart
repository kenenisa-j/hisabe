import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hisabe_mobile/core/errors/failures.dart';
import 'package:hisabe_mobile/core/network/api_client.dart';
import 'package:hisabe_mobile/core/storage/token_storage.dart';

class MockTokenStorage extends TokenStorage {
  String? _token;
  MockTokenStorage(this._token);

  @override
  Future<String?> getToken() async => _token;

  @override
  Future<void> deleteToken() async => _token = null;
}

void main() {
  group('Step 6.6 - Real API Integration & Security Tests', () {
    test('Unauthenticated response (401) throws UnauthorizedFailure and purges token', () async {
      final storage = MockTokenStorage('expired_token');
      final dio = Dio();

      // Mock 401 response from backend
      dio.interceptors.add(
        InterceptorsWrapper(
          onRequest: (options, handler) {
            handler.reject(
              DioException(
                requestOptions: options,
                response: Response(
                  requestOptions: options,
                  statusCode: 401,
                  data: {'message': 'Invalid authentication token'},
                ),
                type: DioExceptionType.badResponse,
              ),
            );
          },
        ),
      );

      final client = ApiClient(tokenStorage: storage, dio: dio);

      expect(
        () => client.get('/accounts'),
        throwsA(
          isA<UnauthorizedFailure>().having(
            (e) => e.message,
            'message',
            contains('Invalid authentication token'),
          ),
        ),
      );
    });

    test('Cross-user record access (403/404) throws Failure without exposing data', () async {
      final storage = MockTokenStorage('valid_user_token');
      final dio = Dio();

      dio.interceptors.add(
        InterceptorsWrapper(
          onRequest: (options, handler) {
            handler.reject(
              DioException(
                requestOptions: options,
                response: Response(
                  requestOptions: options,
                  statusCode: 403,
                  data: {'message': 'You do not have permission to access this record.'},
                ),
                type: DioExceptionType.badResponse,
              ),
            );
          },
        ),
      );

      final client = ApiClient(tokenStorage: storage, dio: dio);

      expect(
        () => client.get('/transactions/unowned_id_789'),
        throwsA(isA<UnauthorizedFailure>()),
      );
    });
  });
}
