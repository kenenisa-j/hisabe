import 'dart:io';

import 'package:dio/dio.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../errors/failures.dart';
import '../storage/token_storage.dart';
import 'api_endpoints.dart';

class ApiClient {
  final Dio _dio;
  final TokenStorage _tokenStorage;

  ApiClient({required this._tokenStorage, Dio? dio})
    : _dio =
          dio ??
          Dio(
            BaseOptions(
              baseUrl: ApiEndpoints.baseUrl,
              connectTimeout: const Duration(seconds: 12),
              receiveTimeout: const Duration(seconds: 15),
              sendTimeout: const Duration(seconds: 15),
              headers: {
                HttpHeaders.contentTypeHeader: 'application/json',
                HttpHeaders.acceptHeader: 'application/json',
              },
            ),
          ) {
    _initInterceptors();
  }

  void updateBaseUrl(String newUrl) {
    _dio.options.baseUrl = newUrl;
  }

  void _initInterceptors() {
    _dio.interceptors.add(
      InterceptorsWrapper(
        onRequest: (options, handler) async {
          User? user;
          try {
            user = FirebaseAuth.instance.currentUser;
          } catch (_) {
            // Firebase may not be initialized in unit tests
          }

          if (user != null) {
            try {
              // Firebase Auth automatically manages caching and refreshing ID tokens
              final idToken = await user.getIdToken();

              if (idToken != null && idToken.isNotEmpty) {
                options.headers[HttpHeaders.authorizationHeader] =
                    'Bearer $idToken';
                await _tokenStorage.saveToken(idToken);
                return handler.next(options);
              }
            } catch (_) {
              // Network prevented token refresh check
            }
          }

          // Fallback to cached token if user is null or refresh failed
          try {
            final storedToken = await _tokenStorage.getToken();
            if (storedToken != null && storedToken.isNotEmpty) {
              options.headers[HttpHeaders.authorizationHeader] =
                  'Bearer $storedToken';
            }
          } catch (_) {}

          return handler.next(options);
        },
        onError: (DioException error, handler) async {
          final statusCode = error.response?.statusCode;

          // Handle 401 (Unauthorized) with one-time transparent token refresh
          if (statusCode == 401 &&
              error.requestOptions.extra['_hasRetried'] != true) {
            User? user;
            try {
              user = FirebaseAuth.instance.currentUser;
            } catch (_) {}

            if (user != null) {
              try {
                final freshToken = await user.getIdToken(true);
                if (freshToken != null && freshToken.isNotEmpty) {
                  await _tokenStorage.saveToken(freshToken);
                  final opts = error.requestOptions;
                  opts.headers[HttpHeaders.authorizationHeader] =
                      'Bearer $freshToken';
                  opts.extra['_hasRetried'] = true;

                  final retryResponse = await _dio.fetch(opts);
                  return handler.resolve(retryResponse);
                }
              } catch (_) {}
            }
            await _handleRevokedSession();
          } else if (statusCode == 401 || statusCode == 403) {
            await _handleRevokedSession();
          }

          return handler.next(error);
        },
      ),
    );
  }

  /// Clears secure credentials and signs out user on session revocation
  Future<void> _handleRevokedSession() async {
    try {
      await _tokenStorage.deleteToken();
      FirebaseAuth.instance.signOut().catchError((_) {});
    } catch (_) {}
  }

  Future<dynamic> get(
    String path, {
    Map<String, dynamic>? queryParameters,
    Options? options,
  }) async {
    try {
      final response = await _dio.get(
        path,
        queryParameters: queryParameters,
        options: options,
      );
      return response.data;
    } on DioException catch (e) {
      throw _handleDioError(e);
    } catch (e) {
      throw const UnknownFailure();
    }
  }

  Future<dynamic> post(
    String path, {
    dynamic data,
    Map<String, dynamic>? queryParameters,
    Options? options,
  }) async {
    try {
      final response = await _dio.post(
        path,
        data: data,
        queryParameters: queryParameters,
        options: options,
      );
      return response.data;
    } on DioException catch (e) {
      throw _handleDioError(e);
    } catch (e) {
      throw const UnknownFailure();
    }
  }

  Future<dynamic> put(
    String path, {
    dynamic data,
    Map<String, dynamic>? queryParameters,
    Options? options,
  }) async {
    try {
      final response = await _dio.put(
        path,
        data: data,
        queryParameters: queryParameters,
        options: options,
      );
      return response.data;
    } on DioException catch (e) {
      throw _handleDioError(e);
    } catch (e) {
      throw const UnknownFailure();
    }
  }

  Future<dynamic> delete(
    String path, {
    dynamic data,
    Map<String, dynamic>? queryParameters,
    Options? options,
  }) async {
    try {
      final response = await _dio.delete(
        path,
        data: data,
        queryParameters: queryParameters,
        options: options,
      );
      return response.data;
    } on DioException catch (e) {
      throw _handleDioError(e);
    } catch (e) {
      throw const UnknownFailure();
    }
  }

  Failure _handleDioError(DioException error) {
    switch (error.type) {
      case DioExceptionType.connectionTimeout:
        return const NetworkFailure(
          'Connection timed out reaching server. Please check your network or server status.',
        );
      case DioExceptionType.receiveTimeout:
        return const NetworkFailure(
          'Server response timed out. The operation may still be processing.',
        );
      case DioExceptionType.sendTimeout:
        return const NetworkFailure(
          'Request send timed out. Please check your network connection.',
        );
      case DioExceptionType.connectionError:
        return const NetworkFailure(
          'Cannot connect to server. Please ensure the server is running and accessible.',
        );

      case DioExceptionType.badResponse:
        final statusCode = error.response?.statusCode;
        final responseData = error.response?.data;
        String message = 'An error occurred';

        if (responseData is Map<String, dynamic>) {
          if (responseData.containsKey('error') &&
              responseData['error'] != null) {
            message = responseData['error'].toString();
          } else if (responseData.containsKey('message') &&
              responseData['message'] != null) {
            message = responseData['message'].toString();
          }
        }

        if (statusCode == 401) {
          return UnauthorizedFailure(
            message != 'An error occurred'
                ? message
                : 'Session expired. Please log in again.',
            401,
          );
        } else if (statusCode == 403) {
          return UnauthorizedFailure('Access forbidden (403): $message', 403);
        } else if (statusCode == 404) {
          return ServerFailure('Resource not found (404).', statusCode: 404);
        } else if (statusCode == 400 || statusCode == 422) {
          return InvalidInputFailure(message, statusCode: statusCode);
        } else if (statusCode != null && statusCode >= 500) {
          return ServerFailure(
            message != 'An error occurred'
                ? message
                : 'Server error ($statusCode). Please try again later.',
            statusCode: statusCode,
          );
        }
        return ServerFailure(message, statusCode: statusCode);

      default:
        return const NetworkFailure(
          'Network communication failed. Please check connection.',
        );
    }
  }
}

final apiClientProvider = Provider<ApiClient>((ref) {
  return ApiClient(tokenStorage: TokenStorage());
});
