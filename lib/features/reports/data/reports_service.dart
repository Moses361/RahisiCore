import '../../../core/network/api_client.dart';

class ReportsService {
  final ApiClient apiClient;

  ReportsService(this.apiClient);

  Future<Map<String, dynamic>> getSummary({
    required String businessId,
    String? from,
    String? to,
    String? branchId,
  }) async {
    final response = await apiClient.dio.get(
      '/businesses/$businessId/reports/summary',
      queryParameters: {
        if (from != null) 'from': from,
        if (to != null) 'to': to,
        if (branchId != null && branchId.isNotEmpty) 'branchId': branchId,
      },
    );

    return Map<String, dynamic>.from(response.data as Map);
  }
}
