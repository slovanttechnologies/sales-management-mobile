class AttendanceModel {
  final int id;
  final String attendanceDate;
  final String? checkInTime;
  final String? checkOutTime;
  final String? checkInAddress;
  final String? checkOutAddress;
  final double workHours;
  final int lateMinutes;
  final String status;
  final String? remarks;

  const AttendanceModel({
    required this.id,
    required this.attendanceDate,
    this.checkInTime,
    this.checkOutTime,
    this.checkInAddress,
    this.checkOutAddress,
    required this.workHours,
    required this.lateMinutes,
    required this.status,
    this.remarks,
  });

  bool get isCheckedIn => checkInTime != null && checkInTime!.isNotEmpty;
  bool get isCheckedOut => checkOutTime != null && checkOutTime!.isNotEmpty;

  factory AttendanceModel.fromJson(Map<String, dynamic> json) {
    return AttendanceModel(
      id: _toInt(json['id']),
      attendanceDate:
          (json['attendance_date'] ?? json['attendanceDate'] ?? '').toString(),
      checkInTime:
          (json['check_in_time'] ?? json['checkInTime'])?.toString(),
      checkOutTime:
          (json['check_out_time'] ?? json['checkOutTime'])?.toString(),
      checkInAddress:
          (json['check_in_address'] ?? json['location_address'])?.toString(),
      checkOutAddress: json['check_out_address']?.toString(),
      workHours: _toDouble(json['work_hours'] ?? json['workHours']),
      lateMinutes: _toInt(json['late_minutes'] ?? json['lateMinutes']),
      status: (json['status'] ?? 'present').toString(),
      remarks: json['remarks']?.toString(),
    );
  }
}

int _toInt(dynamic v) =>
    v is int ? v : (v is num ? v.toInt() : int.tryParse('$v') ?? 0);

double _toDouble(dynamic v) =>
    v is double ? v : (v is num ? v.toDouble() : double.tryParse('$v') ?? 0.0);
