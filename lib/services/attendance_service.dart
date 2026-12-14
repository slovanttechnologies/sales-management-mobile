import 'package:uuid/uuid.dart';
import '../core/constants/api_constants.dart';
import '../core/network/api_client.dart';
import '../models/attendance_model.dart';

class AttendanceService {
  final ApiClient _api;
  final _uuid = const Uuid();

  AttendanceService(this._api);

  Future<AttendanceModel?> getTodayAttendance() async {
    final res = await _api.get(ApiConstants.attendanceToday);
    final data = res['data'];
    if (data is Map<String, dynamic>) {
      return AttendanceModel.fromJson(data);
    }
    return null;
  }

  Future<List<AttendanceModel>> getHistory({int page = 1, int limit = 20}) async {
    final res = await _api.get(
      ApiConstants.attendanceHistory,
      queryParameters: {'page': page, 'limit': limit},
    );
    final raw = res['data'];
    if (raw is List) {
      return raw
          .whereType<Map<String, dynamic>>()
          .map(AttendanceModel.fromJson)
          .toList();
    }
    return [];
  }

  Future<AttendanceModel> checkIn({
    required double latitude,
    required double longitude,
    String? address,
    String? remarks,
  }) async {
    final res = await _api.post(
      ApiConstants.attendanceCheckIn,
      data: {
        'latitude': latitude,
        'longitude': longitude,
        'location_address': address ?? 'Field Check-In',
        'remarks': remarks,
        'idempotency_key': _uuid.v4(),
      },
    );
    return AttendanceModel.fromJson(res['data'] as Map<String, dynamic>);
  }

  Future<AttendanceModel> checkOut({
    required double latitude,
    required double longitude,
    String? address,
    String? remarks,
  }) async {
    final res = await _api.post(
      ApiConstants.attendanceCheckOut,
      data: {
        'latitude': latitude,
        'longitude': longitude,
        'location_address': address ?? 'Field Check-Out',
        'remarks': remarks,
      },
    );
    return AttendanceModel.fromJson(res['data'] as Map<String, dynamic>);
  }
}
