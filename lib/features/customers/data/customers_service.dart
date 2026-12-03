import '../../../core/network/api_client.dart';

class CustomersService {
  final ApiClient apiClient;

  CustomersService(this.apiClient);

  Future<List<Map<String, dynamic>>> getCustomers(
    String businessId, {
    String? search,
  }) async {
    final response = await apiClient.dio.get(
      '/businesses/$businessId/customers',
      queryParameters: {
        if (search != null && search.trim().isNotEmpty) 'search': search.trim(),
      },
    );

    return (response.data as List)
        .map((item) => Map<String, dynamic>.from(item as Map))
        .toList();
  }

  Future<Map<String, dynamic>> createCustomer({
    required String businessId,
    required String name,
    String? phone,
    String? email,
    String? address,
    String? notes,
  }) async {
    final response = await apiClient.dio.post(
      '/businesses/$businessId/customers',
      data: {
        'name': name.trim(),
        if (phone?.trim().isNotEmpty == true) 'phone': phone!.trim(),
        if (email?.trim().isNotEmpty == true) 'email': email!.trim(),
        if (address?.trim().isNotEmpty == true) 'address': address!.trim(),
        if (notes?.trim().isNotEmpty == true) 'notes': notes!.trim(),
      },
    );

    return Map<String, dynamic>.from(response.data as Map);
  }

  Future<Map<String, dynamic>> updateCustomer({
    required String businessId,
    required String customerId,
    required String name,
    String? phone,
    String? email,
    String? address,
    String? notes,
    bool? isActive,
  }) async {
    final response = await apiClient.dio.patch(
      '/businesses/$businessId/customers/$customerId',
      data: {
        'name': name.trim(),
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
