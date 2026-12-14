import '../core/constants/api_constants.dart';
import '../core/network/api_client.dart';
import '../models/field_ops_models.dart';
import '../models/retailer_model.dart';

class InsightsService {
  final ApiClient _api;

  InsightsService(this._api);

  Future<Map<String, dynamic>> getCurrentTarget() async {
    final res = await _api.get(ApiConstants.targetsCurrent);
    final data = (res['data'] as Map<String, dynamic>?) ?? {};
    final rawList = data['achievements'];
    final items = rawList is List
        ? rawList
            .whereType<Map<String, dynamic>>()
            .map(TargetAchievementItem.fromJson)
            .toList()
        : <TargetAchievementItem>[];
    return {
      'period': (data['period'] ?? '').toString(),
      'achievements': items,
    };
  }

  Future<Map<String, dynamic>> getSalesSummary() async {
    final res = await _api.get(ApiConstants.salesSummary);
    return (res['data'] as Map<String, dynamic>?) ?? {};
  }

  Future<List<Map<String, dynamic>>> getSalesReport() async {
    final res = await _api.get(ApiConstants.reportSales);
    final raw = res['data'];
    if (raw is List) {
      return raw.whereType<Map<String, dynamic>>().toList();
    }
    return [];
  }

  Future<List<RetailerModel>> getNearbyRetailers({
    required double latitude,
    required double longitude,
    int radiusMeters = 10000,
  }) async {
    try {
      final res = await _api.get(
        ApiConstants.mapNearbyRetailers,
        queryParameters: {
          'latitude': latitude,
          'longitude': longitude,
          'radius': radiusMeters,
        },
      );
      final raw = res['data'];
      if (raw is List && raw.isNotEmpty) {
        return raw
            .whereType<Map<String, dynamic>>()
            .map(RetailerModel.fromJson)
            .toList();
      }
    } catch (_) {}

    // Fallback to all map retailers if none within radius
    final res = await _api.get(ApiConstants.mapRetailers);
    final raw = res['data'];
    if (raw is List) {
      return raw
          .whereType<Map<String, dynamic>>()
          .map(RetailerModel.fromJson)
          .toList();
    }
    return [];
  }

  Future<List<ExpenseModel>> getExpenses({int? employeeId}) async {
    final res = await _api.get(
      ApiConstants.expenses,
      queryParameters: {
        if (employeeId != null) 'employee_id': employeeId,
      },
    );
    final raw = res['data'];
    if (raw is List) {
      return raw
          .whereType<Map<String, dynamic>>()
          .map(ExpenseModel.fromJson)
          .toList();
    }
    return [];
  }

  Future<void> createExpense({
    required int employeeId,
    required String category,
    required double amount,
    required String expenseDate,
    required String description,
    String? receiptUrl,
  }) async {
    await _api.post(
      ApiConstants.expenses,
      data: {
        'employee_id': employeeId,
        'expense_type': category,
        'category': category,
        'amount': amount,
        'expense_date': expenseDate,
        'description': description.trim(),
        if (receiptUrl != null) 'receipt_url': receiptUrl,
      },
    );
  }

  Future<List<AttendanceCorrectionModel>> getCorrections({
    int? employeeId,
  }) async {
    final res = await _api.get(
      ApiConstants.attendanceCorrections,
      queryParameters: {
        if (employeeId != null) 'employee_id': employeeId,
      },
    );
    final raw = res['data'];
    if (raw is List) {
      return raw
          .whereType<Map<String, dynamic>>()
          .map(AttendanceCorrectionModel.fromJson)
          .toList();
    }
    return [];
  }

  Future<void> submitCorrection({
    required int employeeId,
    required String attendanceDate,
    required String requestedCheckIn,
    required String requestedCheckOut,
    required String reason,
  }) async {
    await _api.post(
      ApiConstants.attendanceCorrections,
      data: {
        'employee_id': employeeId,
        'attendance_date': attendanceDate,
        'requested_check_in': requestedCheckIn,
        'requested_check_out': requestedCheckOut,
        'reason': reason.trim(),
      },
    );
  }

  Future<String> uploadImage(String filePath) async {
    final res = await _api.uploadFile(ApiConstants.upload, filePath);
    final data = (res['data'] as Map<String, dynamic>?) ?? {};
    return (data['fileUrl'] ?? data['path'] ?? '').toString();
  }
}
