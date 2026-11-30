import '../../../core/network/api_client.dart';

class BusinessesService {
  final ApiClient apiClient;

  BusinessesService(this.apiClient);

  Future<List<Map<String, dynamic>>> getBusinesses() async {
    final response = await apiClient.dio.get('/businesses');
    return _toList(response.data);
  }

  Future<Map<String, dynamic>> getBusiness(String businessId) async {
    final response = await apiClient.dio.get('/businesses/$businessId');
    return Map<String, dynamic>.from(response.data as Map);
  }

  Future<List<Map<String, dynamic>>> getBranches(
    String businessId,
  ) async {
    final response = await apiClient.dio.get(
      '/businesses/$businessId/branches',
    );
    return _toList(response.data);
  }

  Future<Map<String, dynamic>> createBusiness({
    required String name,
    required String industry,
  }) async {
    final response = await apiClient.dio.post(
      '/businesses',
      data: {
        'name': name,
        'industry': industry,
      },
    );

    return Map<String, dynamic>.from(response.data as Map);
  }

  Future<Map<String, dynamic>> createBranch({
    required String businessId,
    required String name,
    required String code,
  }) async {
    final response = await apiClient.dio.post(
      '/businesses/$businessId/branches',
      data: {
        'name': name,
        'code': code,
      },
    );

    return Map<String, dynamic>.from(response.data as Map);
  }

  List<Map<String, dynamic>> _toList(dynamic data) {
    return (data as List)
        .map((item) => Map<String, dynamic>.from(item as Map))
        .toList();
  }
}
