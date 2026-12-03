import 'package:dio/dio.dart';

import '../../../core/network/api_client.dart';
import '../../../core/storage/token_storage.dart';

class AuthService {
  final ApiClient apiClient;
  final TokenStorage tokenStorage;

  AuthService(this.apiClient, this.tokenStorage);

  Future<Map<String, dynamic>> login({
    required String email,
    required String password,
  }) async {
    final response = await apiClient.dio.post(
      '/auth/login',
      data: {'email': email.trim(), 'password': password},
    );

    return _saveSession(response.data);
  }

  Future<Map<String, dynamic>> register({
    required String fullName,
    required String email,
    required String password,
  }) async {
    final response = await apiClient.dio.post(
      '/auth/register',
      data: {
        'fullName': fullName.trim(),
        'email': email.trim(),
        'password': password,
      },
    );

    return _saveSession(response.data);
  }

  Future<Map<String, dynamic>> _saveSession(dynamic responseData) async {
    final data = Map<String, dynamic>.from(responseData as Map);

    await tokenStorage.saveTokens(
      accessToken: data['accessToken'] as String,
      refreshToken: data['refreshToken'] as String,
    );

    return Map<String, dynamic>.from(data['user'] as Map);
  }

  Future<Map<String, dynamic>?> restoreSession() async {
    final refreshToken = await tokenStorage.getRefreshToken();

    if (refreshToken == null || refreshToken.isEmpty) {
      return null;
    }

    try {
      final response = await apiClient.dio.get('/auth/me');

      return Map<String, dynamic>.from(response.data as Map);
    } on DioException catch (error) {
      final statusCode = error.response?.statusCode;

      if (statusCode == 401 || statusCode == 403) {
        await tokenStorage.clear();
        return null;
      }

      rethrow;
    }
  }

  Future<void> logout() async {
    try {
      await apiClient.dio.post('/auth/logout');
    } finally {
      await tokenStorage.clear();
    }
  }
}
