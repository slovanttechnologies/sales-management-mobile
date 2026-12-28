class ApiConstants {
  /// Default base URL for Android Emulator reaching host machine localhost:5000
  static const String defaultBaseUrl = 'http://10.0.2.2:5000/api/mobile';

  // Auth & Profile
  static const String login = '/login';
  static const String refreshToken = '/refresh-token';
  static const String logout = '/logout';
  static const String me = '/me';
  static const String profile = '/profile';
  static const String profileAvatar = '/profile/avatar';
  static const String changePassword = '/change-password';

  // Dashboard
  static const String dashboard = '/dashboard';

  // Attendance
  static const String attendanceCheckIn = '/attendance/check-in';
  static const String attendanceCheckOut = '/attendance/check-out';
  static const String attendanceToday = '/attendance/today';
  static const String attendanceHistory = '/attendance/history';

  // Location
  static const String location = '/location';
  static const String locationBulk = '/location/bulk';

  // Beats & Retailers
  static const String beats = '/beats';
  static const String beatsToday = '/beats/today';
  static String beatRetailers(int id) => '/beats/$id/retailers';

  static const String retailers = '/retailers';
  static String retailerById(int id) => '/retailers/$id';
  static String retailerOrders(int id) => '/retailers/$id/orders';
  static String retailerVisits(int id) => '/retailers/$id/visits';

  // Visits
  static const String visitsCheckIn = '/visits/check-in';
  static const String visitsCheckOut = '/visits/check-out';
  static const String visitsToday = '/visits/today';
  static const String visitsHistory = '/visits/history';

  // Orders
  static const String orders = '/orders';
  static String orderById(int id) => '/orders/$id';
  static String cancelOrder(int id) => '/orders/$id/cancel';

  // Products, Categories & Stock
  static const String products = '/products';
  static String productById(int id) => '/products/$id';
  static const String categories = '/categories';
  static const String skus = '/skus';
  static const String stock = '/stock';
  static const String stockSummary = '/stock/summary';

  // Sales & Targets
  static const String salesSummary = '/sales/summary';
  static const String salesDaily = '/sales/daily';
  static const String salesWeekly = '/sales/weekly';
  static const String salesMonthly = '/sales/monthly';
  static const String targets = '/targets';
  static const String targetsCurrent = '/targets/current';
  static const String targetsAchievement = '/targets/achievement';

  // Reports
  static const String reportSales = '/reports/sales';
  static const String reportOrders = '/reports/orders';
  static const String reportVisits = '/reports/visits';
  static const String reportAttendance = '/reports/attendance';

  // Map / Nearby Retailers
  static const String mapRetailers = '/map/retailers';
  static const String mapNearbyRetailers = '/map/nearby-retailers';

  // Leaves
  static const String leaves = '/leaves';
  static const String leaveTypes = '/leave-types';
  static String cancelLeave(int id) => '/leaves/$id/cancel';

  // Notifications & Announcements
  static const String notifications = '/notifications';
  static const String notificationsUnreadCount = '/notifications/unread-count';
  static const String notificationsReadAll = '/notifications/read-all';
  static String notificationRead(int id) => '/notifications/$id/read';
  static const String announcements = '/announcements';

  // Sync & Uploads
  static const String sync = '/sync';
  static const String syncStatus = '/sync/status';
  static const String upload = '/upload';

  // Root /api endpoints (outside /api/mobile)
  static const String expenses = '/../expenses';
  static const String attendanceCorrections =
      '/../employees/attendance/corrections';
}
