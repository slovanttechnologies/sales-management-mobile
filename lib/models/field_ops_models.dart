class TargetAchievementItem {
  final String targetType;
  final double target;
  final double achieved;
  final double remaining;
  final int percentage;
  final String unit;

  const TargetAchievementItem({
    required this.targetType,
    required this.target,
    required this.achieved,
    required this.remaining,
    required this.percentage,
    required this.unit,
  });

  factory TargetAchievementItem.fromJson(Map<String, dynamic> json) {
    return TargetAchievementItem(
      targetType: (json['targetType'] ?? json['target_type'] ?? 'Target').toString(),
      target: _toDouble(json['target']),
      achieved: _toDouble(json['achieved']),
      remaining: _toDouble(json['remaining']),
      percentage: _toInt(json['percentage']),
      unit: (json['unit'] ?? '').toString(),
    );
  }
}

class ExpenseModel {
  final int id;
  final String category;
  final double amount;
  final String expenseDate;
  final String description;
  final String? receiptUrl;
  final String status;

  const ExpenseModel({
    required this.id,
    required this.category,
    required this.amount,
    required this.expenseDate,
    required this.description,
    this.receiptUrl,
    required this.status,
  });

  factory ExpenseModel.fromJson(Map<String, dynamic> json) {
    return ExpenseModel(
      id: _toInt(json['id']),
      category: (json['expense_type'] ?? json['category'] ?? 'General').toString(),
      amount: _toDouble(json['amount']),
      expenseDate: (json['expense_date'] ?? json['created_at'] ?? '').toString(),
      description: (json['description'] ?? json['remarks'] ?? '').toString(),
      receiptUrl: json['receipt_url']?.toString(),
      status: (json['status'] ?? 'pending').toString(),
    );
  }
}

class AttendanceCorrectionModel {
  final int id;
  final String attendanceDate;
  final String? requestedCheckIn;
  final String? requestedCheckOut;
  final String reason;
  final String status;

  const AttendanceCorrectionModel({
    required this.id,
    required this.attendanceDate,
    this.requestedCheckIn,
    this.requestedCheckOut,
    required this.reason,
    required this.status,
  });

  factory AttendanceCorrectionModel.fromJson(Map<String, dynamic> json) {
    return AttendanceCorrectionModel(
      id: _toInt(json['id']),
      attendanceDate: (json['attendance_date'] ?? '').toString(),
      requestedCheckIn: json['requested_check_in']?.toString(),
      requestedCheckOut: json['requested_check_out']?.toString(),
      reason: (json['reason'] ?? '').toString(),
      status: (json['status'] ?? 'pending').toString(),
    );
  }
}

int _toInt(dynamic v) =>
    v is int ? v : (v is num ? v.toInt() : int.tryParse('$v') ?? 0);

double _toDouble(dynamic v) =>
    v is double ? v : (v is num ? v.toDouble() : double.tryParse('$v') ?? 0.0);
