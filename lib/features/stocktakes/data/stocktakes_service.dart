import '../../../core/network/api_client.dart';

class StocktakesService {
  final ApiClient apiClient;

  StocktakesService(this.apiClient);

  String _path(String businessId) => '/businesses/$businessId/stocktakes';

  Future<List<Map<String, dynamic>>> getStocktakes(String businessId) async {
    final response = await apiClient.dio.get(_path(businessId));
    return _toList(response.data);
  }

  Future<Map<String, dynamic>> getStocktake({
    required String businessId,
    required String stocktakeId,
  }) async {
    final response = await apiClient.dio.get(
      '${_path(businessId)}/$stocktakeId',
    );
    return Map<String, dynamic>.from(response.data as Map);
  }

  Future<Map<String, dynamic>> createStocktake({
    required String businessId,
    required String branchId,
    String? notes,
  }) async {
    final response = await apiClient.dio.post(
      _path(businessId),
      data: {
        'branchId': branchId,
        if (notes?.trim().isNotEmpty == true) 'notes': notes!.trim(),
      },
    );
    return Map<String, dynamic>.from(response.data as Map);
  }

  Future<Map<String, dynamic>> recordCount({
    required String businessId,
    required String stocktakeId,
    required String itemId,
    required double countedQuantity,
  }) async {
    final response = await apiClient.dio.patch(
      '${_path(businessId)}/$stocktakeId/items/$itemId/count',
      data: {'countedQuantity': countedQuantity},
    );
    return Map<String, dynamic>.from(response.data as Map);
  }

  Future<Map<String, dynamic>> completeStocktake({
    required String businessId,
    required String stocktakeId,
  }) async {
    final response = await apiClient.dio.patch(
      '${_path(businessId)}/$stocktakeId/complete',
    );
    return Map<String, dynamic>.from(response.data as Map);
  }

  Future<Map<String, dynamic>> cancelStocktake({
    required String businessId,
    required String stocktakeId,
  }) async {
    final response = await apiClient.dio.patch(
      '${_path(businessId)}/$stocktakeId/cancel',
    );
    return Map<String, dynamic>.from(response.data as Map);
  }

  List<Map<String, dynamic>> _toList(dynamic data) {
    return (data as List)
        .map((item) => Map<String, dynamic>.from(item as Map))
        .toList();
  }
}
