import '../../../core/network/api_client.dart';

class ExpensesService {
  final ApiClient apiClient;

  ExpensesService(this.apiClient);

  Future<List<Map<String, dynamic>>> getExpenses(
    String businessId, {
    String? search,
    String? category,
    String? from,
    String? to,
  }) async {
    final response = await apiClient.dio.get(
      '/businesses/$businessId/expenses',
      queryParameters: {
        if (search != null && search.trim().isNotEmpty) 'search': search.trim(),
        if (category != null) 'category': category,
        if (from != null) 'from': from,
        if (to != null) 'to': to,
      },
    );

    return (response.data as List)
        .map((item) => Map<String, dynamic>.from(item as Map))
        .toList();
  }

  Future<Map<String, dynamic>> getSummary(
    String businessId, {
    String? category,
    String? from,
    String? to,
  }) async {
    final response = await apiClient.dio.get(
      '/businesses/$businessId/expenses/summary',
      queryParameters: {
        if (category != null) 'category': category,
        if (from != null) 'from': from,
        if (to != null) 'to': to,
      },
    );

    return Map<String, dynamic>.from(response.data as Map);
  }

  Future<Map<String, dynamic>> createExpense({
    required String businessId,
    required String description,
    required String category,
    required double amount,
    required String paymentMethod,
    required String branchId,
    required String expenseDate,
    String? reference,
    String? notes,
  }) async {
    final response = await apiClient.dio.post(
      '/businesses/$businessId/expenses',
      data: {
        'description': description.trim(),
        'category': category,
        'amount': amount,
        'paymentMethod': paymentMethod,
        'branchId': branchId,
        'expenseDate': expenseDate,
        if (reference?.trim().isNotEmpty == true)
          'reference': reference!.trim(),
        if (notes?.trim().isNotEmpty == true) 'notes': notes!.trim(),
      },
    );

    return Map<String, dynamic>.from(response.data as Map);
  }

  Future<Map<String, dynamic>> updateExpense({
    required String businessId,
    required String expenseId,
    required String description,
    required String category,
    required double amount,
    required String paymentMethod,
    required String expenseDate,
    String? reference,
    String? notes,
  }) async {
    final response = await apiClient.dio.patch(
      '/businesses/$businessId/expenses/$expenseId',
      data: {
        'description': description.trim(),
        'category': category,
        'amount': amount,
        'paymentMethod': paymentMethod,
        'expenseDate': expenseDate,
        'reference': reference?.trim(),
        'notes': notes?.trim(),
      },
    );

    return Map<String, dynamic>.from(response.data as Map);
  }
}
