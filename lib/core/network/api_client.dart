import 'dart:async';
import 'package:dio/dio.dart';
import '../constants/api_constants.dart';
import '../../services/storage_service.dart';
import 'api_exception.dart';

class ApiClient {
  final StorageService _storage;
  late final Dio _dio;
  final void Function()? onSessionExpired;

  bool _isRefreshing = false;
  Completer<String?>? _refreshCompleter;

  ApiClient(this._storage, {this.onSessionExpired}) {
    _dio = Dio(
      BaseOptions(
        baseUrl: ApiConstants.defaultBaseUrl,
        connectTimeout: const Duration(seconds: 15),
        receiveTimeout: const Duration(seconds: 20),
        headers: {
          'Content-Type': 'application/json',
          'Accept': 'application/json',
        },
      ),
    );

    _dio.interceptors.add(
      InterceptorsWrapper(
        onRequest: (options, handler) async {
          options.baseUrl = await _storage.getBaseUrl();
          final token = await _storage.getAccessToken();
          if (token != null && token.isNotEmpty) {
            options.headers['Authorization'] = 'Bearer $token';
          }
          handler.next(options);
        },
        onError: (error, handler) async {
          final status = error.response?.statusCode;
          final requestPath = error.requestOptions.path;
          final isAuthEndpoint =
              requestPath.contains(ApiConstants.login) ||
              requestPath.contains(ApiConstants.refreshToken);

          if (status == 401 && !isAuthEndpoint) {
            final newToken = await _tryRefreshToken();
            if (newToken != null) {
              final opts = error.requestOptions;
              opts.headers['Authorization'] = 'Bearer $newToken';
              try {
                final retryResponse = await _dio.fetch(opts);
                return handler.resolve(retryResponse);
              } catch (e) {
                return handler.next(error);
              }
            } else {
              await _storage.clearAuth();
              onSessionExpired?.call();
            }
          }
          handler.next(error);
        },
      ),
    );
  }

  Future<String?> _tryRefreshToken() async {
    if (_isRefreshing && _refreshCompleter != null) {
      return _refreshCompleter!.future;
    }

    _isRefreshing = true;
    _refreshCompleter = Completer<String?>();

    try {
      final refreshToken = await _storage.getRefreshToken();
      if (refreshToken == null || refreshToken.isEmpty) {
        _refreshCompleter!.complete(null);
        return null;
      }

      final baseUrl = await _storage.getBaseUrl();
      final refreshDio = Dio(BaseOptions(baseUrl: baseUrl));
      final response = await refreshDio.post(
        ApiConstants.refreshToken,
        data: {'refreshToken': refreshToken},
      );

      final data = response.data?['data'] as Map<String, dynamic>?;
      final newToken =
          (data?['token'] ?? data?['accessToken'])?.toString();
      final newRefresh = data?['refreshToken']?.toString();

      if (newToken != null && newToken.isNotEmpty) {
        await _storage.saveTokens(
          accessToken: newToken,
          refreshToken: newRefresh,
        );
        _refreshCompleter!.complete(newToken);
        return newToken;
      }
      _refreshCompleter!.complete(null);
      return null;
    } catch (_) {
      _refreshCompleter!.complete(null);
      return null;
    } finally {
      _isRefreshing = false;
    }
  }

  Future<Map<String, dynamic>> get(
    String path, {
    Map<String, dynamic>? queryParameters,
  }) async {
    try {
      final response = await _dio.get(path, queryParameters: queryParameters);
      return _unwrap(response);
    } on DioException catch (e) {
      throw _handleDioError(e);
    }
  }

  Future<Map<String, dynamic>> post(
    String path, {
    dynamic data,
  }) async {
    try {
      final response = await _dio.post(path, data: data);
      return _unwrap(response);
    } on DioException catch (e) {
      throw _handleDioError(e);
    }
  }

  Future<Map<String, dynamic>> put(
    String path, {
    dynamic data,
  }) async {
    try {
      final response = await _dio.put(path, data: data);
      return _unwrap(response);
    } on DioException catch (e) {
      throw _handleDioError(e);
    }
  }

  Future<Map<String, dynamic>> uploadFile(
    String path,
    String filePath, {
    String fieldName = 'file',
  }) async {
    try {
      final formData = FormData.fromMap({
        fieldName: await MultipartFile.fromFile(filePath),
      });
      final response = await _dio.post(path, data: formData);
      return _unwrap(response);
    } on DioException catch (e) {
      throw _handleDioError(e);
    }
  }

  Map<String, dynamic> _unwrap(Response response) {
    if (response.data is Map<String, dynamic>) {
      return response.data as Map<String, dynamic>;
    }
    return {'success': true, 'data': response.data};
  }

  ApiException _handleDioError(DioException e) {
    if (e.type == DioExceptionType.connectionTimeout ||
        e.type == DioExceptionType.receiveTimeout ||
        e.type == DioExceptionType.sendTimeout) {
      return ApiException('Connection timed out. Please check your network.');
    }
    if (e.type == DioExceptionType.connectionError) {
      return ApiException(
        'Cannot reach server. Verify backend is running and network is connected.',
      );
    }

    final statusCode = e.response?.statusCode;
    final body = e.response?.data;
    if (body is Map<String, dynamic>) {
      final message = body['message']?.toString() ?? 'Request failed';
      final rawErrors = body['errors'];
      final details = <String>[];
      if (rawErrors is List) {
        for (final item in rawErrors) {
          if (item is Map && item['message'] != null) {
            details.add(item['message'].toString());
          } else {
            details.add(item.toString());
          }
        }
      }
      return ApiException(
        details.isNotEmpty ? '${details.first}' : message,
        statusCode: statusCode,
        details: details,
      );
    }

    return ApiException(
      e.message ?? 'An unexpected error occurred',
      statusCode: statusCode,
    );
  }
}
