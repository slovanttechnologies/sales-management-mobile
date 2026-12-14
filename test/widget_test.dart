import 'package:flutter_test/flutter_test.dart';
import 'package:nexsales_mobile/core/utils/formatters.dart';
import 'package:nexsales_mobile/models/dashboard_model.dart';

void main() {
  test('Formatters formats currency and dates correctly', () {
    expect(Formatters.currency(1250), contains('1,250.00'));
    expect(Formatters.compactCurrency(250000), contains('L'));
    expect(Formatters.date(''), '-');
  });

  test('DashboardModel parses backend payload safely', () {
    final model = DashboardModel.fromJson({
      'employee': {
        'name': 'Rahul Sharma',
        'employeeCode': 'EMP-2026-001',
        'designation': 'Senior Sales Executive',
        'branch': 'Bangalore Central Branch',
      },
      'attendance': {
        'status': 'present',
        'isCheckedIn': true,
        'isCheckedOut': false,
        'workingHours': 4.5,
      },
      'beat': {
        'todayBeat': {'id': 2, 'name': 'Madurai South', 'code': 'BEAT-MDS-02'},
        'totalAssignedRetailers': 10,
        'retailersVisitedToday': 4,
        'pendingVisits': 6,
      },
      'salesToday': {'ordersCount': 3, 'totalAmount': 15400, 'pendingOrders': 1},
      'monthlySummary': {
        'totalOrders': 20,
        'totalSales': 120000,
        'averageOrderValue': 6000,
      },
      'catalogSummary': {'activeProducts': 45},
      'unreadNotificationsCount': 2,
    });

    expect(model.employeeName, 'Rahul Sharma');
    expect(model.isCheckedIn, true);
    expect(model.todayBeatName, 'Madurai South');
    expect(model.todaySalesAmount, 15400);
    expect(model.unreadNotificationsCount, 2);
  });
}
