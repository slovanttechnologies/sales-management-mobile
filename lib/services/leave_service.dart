import '../core/constants/api_constants.dart';
import '../core/network/api_client.dart';
import '../models/leave_model.dart';

class LeaveService {
  final ApiClient _api;

  LeaveService(this._api);

  Future<List<LeaveTypeModel>> getLeaveTypes() async {
    final res = await _api.get(ApiConstants.leaveTypes);
    final raw = res['data'];
    if (raw is List) {
      return raw
          .whereType<Map<String, dynamic>>()
          .map(LeaveTypeModel.fromJson)
          .toList();
    }
    return [];
  }

  Future<List<LeaveModel>> getLeaves({int page = 1}) async {
    final res = await _api.get(
      ApiConstants.leaves,
      queryParameters: {'page': page, 'limit': 25},
    );
    final raw = res['data'];
    if (raw is List) {
      return raw
          .whereType<Map<String, dynamic>>()
          .map(LeaveModel.fromJson)
          .toList();
    }
    return [];
  }

  Future<LeaveModel> applyLeave({
    required int leaveTypeId,
    required String fromDate,
    required String toDate,
    required String reason,
    bool isHalfDay = false,
  }) async {
    final res = await _api.post(
      ApiConstants.leaves,
      data: {
        'leave_type_id': leaveTypeId,
        'from_date': fromDate,
        'to_date': toDate,
        'is_half_day': isHalfDay,
        'reason': reason.trim(),
      },
    );
    return LeaveModel.fromJson(res['data'] as Map<String, dynamic>);
  }

  Future<void> cancelLeave(int id, {String? reason}) async {
    await _api.post(
      ApiConstants.cancelLeave(id),
      data: {'reason': reason ?? 'Cancelled by employee'},
    );
  }
}
