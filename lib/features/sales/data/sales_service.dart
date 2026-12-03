import '../../../core/network/api_client.dart';

class SalesService {
  final ApiClient apiClient;

  SalesService(this.apiClient);

  Future<List<Map<String, dynamic>>> getSales({
    required String businessId,
    String? branchId,
  }) async {
    final response = await apiClient.dio.get(
      '/businesses/$businessId/sales',
      queryParameters: {if (branchId != null) 'branchId': branchId},
    );

    return _toList(response.data);
  }

  Future<Map<String, dynamic>> getSale({
    required String businessId,
    required String saleId,
  }) async {
    final response = await apiClient.dio.get(
      '/businesses/$businessId/sales/$saleId',
    );

    return Map<String, dynamic>.from(response.data as Map);
  }

  Future<Map<String, dynamic>> createSale({
    required String businessId,
    required String branchId,
    required List<Map<String, dynamic>> items,
    required List<Map<String, dynamic>> payments,
    double discountAmount = 0,
    String? customerId,
    String? notes,
  }) async {
    final response = await apiClient.dio.post(
      '/businesses/$businessId/sales',
      data: {
        'branchId': branchId,
        'items': items,
        'payments': payments,
        'discountAmount': discountAmount,
        if (customerId != null) 'customerId': customerId,
        if (notes != null && notes.trim().isNotEmpty) 'notes': notes.trim(),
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
