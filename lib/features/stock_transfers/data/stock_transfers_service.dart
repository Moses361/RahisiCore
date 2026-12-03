import '../../../core/network/api_client.dart';

class StockTransfersService {
  final ApiClient apiClient;

  StockTransfersService(this.apiClient);

  String _path(String businessId) =>
      '/businesses/$businessId/stock-transfers';

  Future<List<Map<String, dynamic>>> getTransfers({
    required String businessId,
  }) async {
    final response = await apiClient.dio.get(_path(businessId));
    return _toList(response.data);
  }

  Future<Map<String, dynamic>> createTransfer({
    required String businessId,
    required String fromBranchId,
    required String toBranchId,
    required List<Map<String, dynamic>> items,
    String? notes,
  }) async {
    final response = await apiClient.dio.post(
      _path(businessId),
      data: {
        'fromBranchId': fromBranchId,
        'toBranchId': toBranchId,
        'items': items,
        if (notes != null && notes.trim().isNotEmpty)
          'notes': notes.trim(),
      },
    );
    return Map<String, dynamic>.from(response.data as Map);
  }

  Future<Map<String, dynamic>> dispatch({
    required String businessId,
    required String transferId,
  }) async {
    final response = await apiClient.dio.patch(
      '${_path(businessId)}/$transferId/dispatch',
    );
    return Map<String, dynamic>.from(response.data as Map);
  }

  Future<Map<String, dynamic>> receive({
    required String businessId,
    required String transferId,
    required List<Map<String, dynamic>> items,
    bool finalize = false,
  }) async {
    final response = await apiClient.dio.patch(
      '${_path(businessId)}/$transferId/receive',
      data: {
        'items': items,
        'finalize': finalize,
      },
    );
    return Map<String, dynamic>.from(response.data as Map);
  }

  Future<Map<String, dynamic>> cancel({
    required String businessId,
    required String transferId,
  }) async {
    final response = await apiClient.dio.patch(
      '${_path(businessId)}/$transferId/cancel',
    );
    return Map<String, dynamic>.from(response.data as Map);
  }

  List<Map<String, dynamic>> _toList(dynamic data) {
    return (data as List)
        .map((item) => Map<String, dynamic>.from(item as Map))
        .toList();
  }
}
