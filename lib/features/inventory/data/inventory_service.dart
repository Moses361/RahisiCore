import '../../../core/network/api_client.dart';

class InventoryService {
  final ApiClient apiClient;

  InventoryService(this.apiClient);

  String _inventoryPath(String businessId, String branchId) {
    return '/businesses/$businessId/branches/$branchId/inventory';
  }

  Future<List<Map<String, dynamic>>> getInventory({
    required String businessId,
    required String branchId,
    String? search,
    bool lowStock = false,
  }) async {
    final response = await apiClient.dio.get(
      _inventoryPath(businessId, branchId),
      queryParameters: {
        if (search != null && search.trim().isNotEmpty)
          'search': search.trim(),
        if (lowStock) 'lowStock': 'true',
      },
    );

    return _toList(response.data);
  }

  Future<Map<String, dynamic>> getProductBalance({
    required String businessId,
    required String branchId,
    required String productId,
  }) async {
    final response = await apiClient.dio.get(
      '${_inventoryPath(businessId, branchId)}/$productId',
    );

    return Map<String, dynamic>.from(response.data as Map);
  }

  Future<List<Map<String, dynamic>>> getMovements({
    required String businessId,
    required String branchId,
  }) async {
    final response = await apiClient.dio.get(
      '${_inventoryPath(businessId, branchId)}/movements',
    );

    return _toList(response.data);
  }

  Future<Map<String, dynamic>> receiveStock({
    required String businessId,
    required String branchId,
    required String productId,
    required double quantity,
    double? reorderLevel,
    String? reference,
    String? reason,
  }) async {
    final response = await apiClient.dio.post(
      '${_inventoryPath(businessId, branchId)}/receive',
      data: {
        'productId': productId,
        'quantity': quantity,
        if (reorderLevel != null) 'reorderLevel': reorderLevel,
        if (reference != null && reference.isNotEmpty)
          'reference': reference,
        if (reason != null && reason.isNotEmpty) 'reason': reason,
      },
    );

    return Map<String, dynamic>.from(response.data as Map);
  }

  Future<Map<String, dynamic>> adjustStock({
    required String businessId,
    required String branchId,
    required String productId,
    required double quantity,
    required String direction,
    required String reason,
    String? reference,
  }) async {
    if (direction != 'IN' && direction != 'OUT') {
      throw ArgumentError('Direction must be IN or OUT');
    }

    final response = await apiClient.dio.post(
      '${_inventoryPath(businessId, branchId)}/adjust',
      data: {
        'productId': productId,
        'quantity': quantity,
        'direction': direction,
        'reason': reason,
        if (reference != null && reference.isNotEmpty)
          'reference': reference,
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
