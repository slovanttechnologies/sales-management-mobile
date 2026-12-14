class LeaveTypeModel {
  final int id;
  final String name;
  final int? maxDaysPerYear;

  const LeaveTypeModel({
    required this.id,
    required this.name,
    this.maxDaysPerYear,
  });

  factory LeaveTypeModel.fromJson(Map<String, dynamic> json) {
    return LeaveTypeModel(
      id: _toInt(json['id']),
      name: (json['name'] ?? json['leave_type_name'] ?? '').toString(),
      maxDaysPerYear: json['max_days_per_year'] != null
          ? _toInt(json['max_days_per_year'])
          : null,
    );
  }
}

class LeaveModel {
  final int id;
  final String leaveTypeName;
  final String fromDate;
  final String toDate;
  final double daysCount;
  final bool isHalfDay;
  final String reason;
  final String status;

  const LeaveModel({
    required this.id,
    required this.leaveTypeName,
    required this.fromDate,
    required this.toDate,
    required this.daysCount,
    required this.isHalfDay,
    required this.reason,
    required this.status,
  });

  bool get canCancel => status.toLowerCase() == 'pending';

  factory LeaveModel.fromJson(Map<String, dynamic> json) {
    final lt = json['LeaveType'] ?? json['leaveType'];
    return LeaveModel(
      id: _toInt(json['id']),
      leaveTypeName: lt is Map
          ? (lt['name'] ?? 'Leave').toString()
          : (json['leave_type_name'] ?? 'Leave').toString(),
      fromDate: (json['from_date'] ?? '').toString(),
      toDate: (json['to_date'] ?? '').toString(),
      daysCount: _toDouble(json['days_count'] ?? 1),
      isHalfDay: json['is_half_day'] == true,
      reason: (json['reason'] ?? '').toString(),
      status: (json['status'] ?? 'pending').toString(),
    );
  }
}

int _toInt(dynamic v) =>
    v is int ? v : (v is num ? v.toInt() : int.tryParse('$v') ?? 0);

double _toDouble(dynamic v) =>
    v is double ? v : (v is num ? v.toDouble() : double.tryParse('$v') ?? 0.0);
