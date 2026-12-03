import '../../../core/network/api_client.dart';

class SuppliersService {
  final ApiClient apiClient;

  SuppliersService(this.apiClient);

  Future<List<Map<String, dynamic>>> getSuppliers(
    String businessId, {
    String? search,
  }) async {
    final response = await apiClient.dio.get(
      '/businesses/$businessId/suppliers',
      queryParameters: {
        if (search != null && search.trim().isNotEmpty)
          'search': search.trim(),
      },
    );

    return (response.data as List)
        .map((item) => Map<String, dynamic>.from(item as Map))
        .toList();
  }

  Future<Map<String, dynamic>> createSupplier({
    required String businessId,
    required String name,
    String? contactPerson,
    String? phone,
    String? email,
    String? address,
    String? notes,
  }) async {
    final response = await apiClient.dio.post(
      '/businesses/$businessId/suppliers',
      data: {
        'name': name,
        if (contactPerson?.trim().isNotEmpty == true)
          'contactPerson': contactPerson!.trim(),
        if (phone?.trim().isNotEmpty == true) 'phone': phone!.trim(),
        if (email?.trim().isNotEmpty == true) 'email': email!.trim(),
        if (address?.trim().isNotEmpty == true) 'address': address!.trim(),
        if (notes?.trim().isNotEmpty == true) 'notes': notes!.trim(),
      },
    );

    return Map<String, dynamic>.from(response.data as Map);
  }

  Future<Map<String, dynamic>> updateSupplier({
    required String businessId,
    required String supplierId,
    required String name,
    String? contactPerson,
    String? phone,
    String? email,
    String? address,
    String? notes,
    bool? isActive,
  }) async {
    final response = await apiClient.dio.patch(
      '/businesses/$businessId/suppliers/$supplierId',
      data: {
        'name': name,
        'contactPerson': contactPerson,
        'phone': phone,
        'email': email,
        'address': address,
        'notes': notes,
        if (isActive != null) 'isActive': isActive,
      },
    );

    return Map<String, dynamic>.from(response.data as Map);
  }
}
