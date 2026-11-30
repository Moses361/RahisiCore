import 'package:dio/dio.dart';

import '../config/api_config.dart';
import '../storage/token_storage.dart';

class ApiClient {
  final TokenStorage tokenStorage;

  late final Dio dio;

  Future<String?>? _refreshFuture;

  ApiClient(this.tokenStorage) {
    dio = Dio(
      BaseOptions(
        baseUrl: ApiConfig.baseUrl,
        connectTimeout: const Duration(seconds: 15),
        receiveTimeout: const Duration(seconds: 15),
        headers: {'Content-Type': 'application/json'},
      ),
    );

    dio.interceptors.add(
      InterceptorsWrapper(
        onRequest: (options, handler) async {
          final token = await tokenStorage.getAccessToken();

          if (token != null && token.isNotEmpty) {
            options.headers['Authorization'] = 'Bearer $token';
          }

          handler.next(options);
        },
        onError: (error, handler) async {
          final statusCode = error.response?.statusCode;
          final options = error.requestOptions;

          final isAuthEndpoint =
              options.path.endsWith('/auth/login') ||
              options.path.endsWith('/auth/refresh');

          final alreadyRetried = options.extra['authRetry'] == true;

          if (statusCode != 401 || isAuthEndpoint || alreadyRetried) {
            handler.next(error);
            return;
          }

          try {
            final newAccessToken = await _refreshAccessToken();

            if (newAccessToken == null) {
              handler.next(error);
              return;
            }

            options.headers['Authorization'] = 'Bearer $newAccessToken';

            options.extra['authRetry'] = true;

            final response = await dio.fetch<dynamic>(options);

            handler.resolve(response);
          } on DioException catch (refreshError) {
            handler.reject(refreshError);
          } catch (_) {
            handler.reject(error);
          }
        },
      ),
    );
  }

  Future<String?> _refreshAccessToken() async {
    _refreshFuture ??= _performRefresh();

    try {
      return await _refreshFuture;
    } finally {
      _refreshFuture = null;
    }
  }

  Future<String?> _performRefresh() async {
    final refreshToken = await tokenStorage.getRefreshToken();

    if (refreshToken == null || refreshToken.isEmpty) {
      return null;
    }

    final refreshDio = Dio(
      BaseOptions(
        baseUrl: ApiConfig.baseUrl,
        connectTimeout: const Duration(seconds: 15),
        receiveTimeout: const Duration(seconds: 15),
        headers: {'Content-Type': 'application/json'},
      ),
    );

    try {
      final response = await refreshDio.post(
        '/auth/refresh',
        data: {'refreshToken': refreshToken},
      );

      final data = Map<String, dynamic>.from(response.data as Map);

      final accessToken = data['accessToken'] as String;
      final newRefreshToken = data['refreshToken'] as String;

      await tokenStorage.saveTokens(
        accessToken: accessToken,
        refreshToken: newRefreshToken,
      );

      return accessToken;
    } on DioException catch (error) {
      final statusCode = error.response?.statusCode;

      if (statusCode == 401 || statusCode == 403) {
        await tokenStorage.clear();
        return null;
      }

      rethrow;
    }
  }
}
