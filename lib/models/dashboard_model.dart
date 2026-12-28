import 'field_ops_models.dart';

class DashboardModel {
  final String employeeName;
  final String employeeCode;
  final String designation;
  final String branch;

  // Attendance
  final String attendanceStatus;
  final bool isCheckedIn;
  final bool isCheckedOut;
  final String? checkInTime;
  final String? checkOutTime;
  final double workingHours;

  // Beat
  final int? todayBeatId;
  final String? todayBeatName;
  final String? todayBeatCode;
  final int totalAssignedRetailers;
  final int retailersVisitedToday;
  final int pendingVisits;

  // Sales Today
  final int todayOrdersCount;
  final double todaySalesAmount;
  final int pendingOrders;

  // Monthly Summary
  final int monthlyTotalOrders;
  final double monthlyTotalSales;
  final double averageOrderValue;

  // Catalog & Notifications
  final int activeProducts;
  final int unreadNotificationsCount;

  // Targets & Performance
  final String targetPeriod;
  final List<TargetAchievementItem> targetAchievements;

  const DashboardModel({
    required this.employeeName,
    required this.employeeCode,
    required this.designation,
    required this.branch,
    required this.attendanceStatus,
    required this.isCheckedIn,
    required this.isCheckedOut,
    this.checkInTime,
    this.checkOutTime,
    required this.workingHours,
    this.todayBeatId,
    this.todayBeatName,
    this.todayBeatCode,
    required this.totalAssignedRetailers,
    required this.retailersVisitedToday,
    required this.pendingVisits,
    required this.todayOrdersCount,
    required this.todaySalesAmount,
    required this.pendingOrders,
    required this.monthlyTotalOrders,
    required this.monthlyTotalSales,
    required this.averageOrderValue,
    required this.activeProducts,
    required this.unreadNotificationsCount,
    this.targetPeriod = '',
    this.targetAchievements = const [],
  });

  factory DashboardModel.fromJson(Map<String, dynamic> json) {
    final emp = (json['employee'] as Map<String, dynamic>?) ?? {};
    final att = (json['attendance'] as Map<String, dynamic>?) ?? {};
    final beat = (json['beat'] as Map<String, dynamic>?) ?? {};
    final todayBeat = beat['todayBeat'] as Map<String, dynamic>?;
    final salesToday = (json['salesToday'] as Map<String, dynamic>?) ?? {};
    final monthly = (json['monthlySummary'] as Map<String, dynamic>?) ?? {};
    final catalog = (json['catalogSummary'] as Map<String, dynamic>?) ?? {};

    return DashboardModel(
      employeeName: (emp['name'] ?? emp['fullName'] ?? '').toString(),
      employeeCode: (emp['employeeCode'] ?? '').toString(),
      designation: (emp['designation'] ?? '').toString(),
      branch: (emp['branch'] ?? '').toString(),
      attendanceStatus: (att['status'] ?? 'Absent').toString(),
      isCheckedIn: att['isCheckedIn'] == true,
      isCheckedOut: att['isCheckedOut'] == true,
      checkInTime: att['checkInTime']?.toString(),
      checkOutTime: att['checkOutTime']?.toString(),
      workingHours: _toDouble(att['workingHours']),
      todayBeatId: todayBeat != null ? _toInt(todayBeat['id']) : null,
      todayBeatName: todayBeat?['name']?.toString(),
      todayBeatCode: todayBeat?['code']?.toString(),
      totalAssignedRetailers: _toInt(beat['totalAssignedRetailers']),
      retailersVisitedToday: _toInt(beat['retailersVisitedToday']),
      pendingVisits: _toInt(beat['pendingVisits']),
      todayOrdersCount: _toInt(salesToday['ordersCount']),
      todaySalesAmount: _toDouble(salesToday['totalAmount']),
      pendingOrders: _toInt(salesToday['pendingOrders']),
      monthlyTotalOrders: _toInt(monthly['totalOrders']),
      monthlyTotalSales: _toDouble(monthly['totalSales']),
      averageOrderValue: _toDouble(monthly['averageOrderValue']),
      activeProducts: _toInt(catalog['activeProducts']),
      unreadNotificationsCount: _toInt(json['unreadNotificationsCount']),
      targetPeriod: (json['targetPeriod'] ?? '').toString(),
      targetAchievements: json['targetAchievements'] is List
          ? (json['targetAchievements'] as List)
              .whereType<Map<String, dynamic>>()
              .map(TargetAchievementItem.fromJson)
              .toList()
          : const [],
    );
  }
}

int _toInt(dynamic v) =>
    v is int ? v : (v is num ? v.toInt() : int.tryParse('$v') ?? 0);

double _toDouble(dynamic v) =>
    v is double ? v : (v is num ? v.toDouble() : double.tryParse('$v') ?? 0.0);
