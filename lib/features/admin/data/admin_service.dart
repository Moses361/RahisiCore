import '../../../core/network/api_client.dart';

class AdminService {
  final ApiClient api;

  AdminService(this.api);

  Future<Map<String, dynamic>> getSummary() async {
    final r = await api.dio.get('/admin/summary');
    return Map<String, dynamic>.from(r.data as Map);
  }

  Future<List<dynamic>> getCustomers({String search = ''}) async {
    final r = await api.dio.get(
      '/admin/customers',
      queryParameters: {
        'page': 1,
        'limit': 50,
        if (search.isNotEmpty) 'search': search,
      },
    );
    return List<dynamic>.from(r.data['data'] as List);
  }

  Future<List<dynamic>> getBusinesses({String search = ''}) async {
    final r = await api.dio.get(
      '/admin/businesses',
      queryParameters: {
        'page': 1,
        'limit': 50,
        if (search.isNotEmpty) 'search': search,
      },
    );
    return List<dynamic>.from(r.data['data'] as List);
  }

  Future<Map<String, dynamic>> getCustomerDetails(String userId) async {
    final r = await api.dio.get('/admin/customers/$userId');
    return Map<String, dynamic>.from(r.data as Map);
  }

  Future<List<dynamic>> getAuditLogs() async {
    final r = await api.dio.get(
      '/admin/audit-logs',
      queryParameters: {'page': 1, 'limit': 50},
    );
    return List<dynamic>.from(r.data['data'] as List);
  }

  Future<void> extendSubscription(
    String businessId,
    int days, {
    String? planCode,
  }) async {
    await api.dio.patch(
      '/admin/businesses/$businessId/extend',
      data: {
        'days': days,
        if (planCode != null && planCode.isNotEmpty) 'planCode': planCode,
      },
    );
  }

  Future<void> suspendBusiness(String businessId) async {
    await api.dio.patch('/admin/businesses/$businessId/suspend');
  }

  Future<void> restoreBusiness(String businessId) async {
    await api.dio.patch('/admin/businesses/$businessId/restore');
  }

  Future<void> revokeSession(String userId, String sessionId) async {
    await api.dio.patch('/admin/customers/$userId/sessions/$sessionId/revoke');
  }
}
