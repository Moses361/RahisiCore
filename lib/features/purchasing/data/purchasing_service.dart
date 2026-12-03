import '../../../core/network/api_client.dart';

class PurchasingService {
  final ApiClient apiClient;

  PurchasingService(this.apiClient);

  String _path(String businessId) {
    return '/businesses/$businessId/purchase-orders';
  }

  Future<List<Map<String, dynamic>>> getPurchaseOrders({
    required String businessId,
    String? status,
  }) async {
    final response = await apiClient.dio.get(
      _path(businessId),
      queryParameters: {
        if (status != null && status.isNotEmpty) 'status': status,
      },
    );

    return _toList(response.data);
  }

  Future<Map<String, dynamic>> getPurchaseOrder({
    required String businessId,
    required String purchaseOrderId,
  }) async {
    final response = await apiClient.dio.get(
      '${_path(businessId)}/$purchaseOrderId',
    );

    return Map<String, dynamic>.from(response.data as Map);
  }

  Future<Map<String, dynamic>> createPurchaseOrder({
    required String businessId,
    required String supplierId,
    required String branchId,
    required List<Map<String, dynamic>> items,
    String? notes,
  }) async {
    final response = await apiClient.dio.post(
      _path(businessId),
      data: {
        'supplierId': supplierId,
        'branchId': branchId,
        'items': items,
        if (notes != null && notes.trim().isNotEmpty) 'notes': notes.trim(),
      },
    );

    return Map<String, dynamic>.from(response.data as Map);
  }

  Future<Map<String, dynamic>> confirmPurchaseOrder({
    required String businessId,
    required String purchaseOrderId,
  }) async {
    final response = await apiClient.dio.patch(
      '${_path(businessId)}/$purchaseOrderId/confirm',
    );

    return Map<String, dynamic>.from(response.data as Map);
  }

  Future<Map<String, dynamic>> receivePurchaseOrder({
    required String businessId,
    required String purchaseOrderId,
    required List<Map<String, dynamic>> items,
    String? notes,
  }) async {
    final response = await apiClient.dio.post(
      '${_path(businessId)}/$purchaseOrderId/receipts',
      data: {
        'items': items,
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
