import '../../../core/network/api_client.dart';

class ProductsService {
  final ApiClient apiClient;

  ProductsService(this.apiClient);

  Future<List<Map<String, dynamic>>> getProducts(
    String businessId, {
    String? search,
  }) async {
    final response = await apiClient.dio.get(
      '/businesses/$businessId/products',
      queryParameters: {
        if (search != null && search.trim().isNotEmpty)
          'search': search.trim(),
      },
    );

    return _toList(response.data);
  }

  Future<Map<String, dynamic>> createProduct({
    required String businessId,
    required String name,
    required String sku,
    required double sellingPrice,
    double costPrice = 0,
    String? categoryId,
    String? barcode,
    String? description,
    String? unit,
  }) async {
    final response = await apiClient.dio.post(
      '/businesses/$businessId/products',
      data: {
        'name': name,
        'sku': sku,
        'sellingPrice': sellingPrice,
        'costPrice': costPrice,
        if (categoryId != null) 'categoryId': categoryId,
        if (barcode != null && barcode.isNotEmpty) 'barcode': barcode,
        if (description != null && description.isNotEmpty)
          'description': description,
        if (unit != null && unit.isNotEmpty) 'unit': unit,
      },
    );

    return Map<String, dynamic>.from(response.data as Map);
  }

  Future<List<Map<String, dynamic>>> getCategories(
    String businessId,
  ) async {
    final response = await apiClient.dio.get(
      '/businesses/$businessId/products/categories',
    );

    return _toList(response.data);
  }

  Future<Map<String, dynamic>> createCategory({
    required String businessId,
    required String name,
    String? description,
  }) async {
    final response = await apiClient.dio.post(
      '/businesses/$businessId/products/categories',
      data: {
        'name': name,
        if (description != null && description.isNotEmpty)
          'description': description,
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
