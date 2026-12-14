import '../core/constants/api_constants.dart';
import '../core/network/api_client.dart';
import '../models/notification_model.dart';

class NotificationService {
  final ApiClient _api;

  NotificationService(this._api);

  Future<List<NotificationModel>> getNotifications() async {
    final res = await _api.get(ApiConstants.notifications);
    final raw = res['data'];
    if (raw is List) {
      return raw
          .whereType<Map<String, dynamic>>()
          .map(NotificationModel.fromJson)
          .toList();
    }
    return [];
  }

  Future<List<AnnouncementModel>> getAnnouncements() async {
    final res = await _api.get(ApiConstants.announcements);
    final raw = res['data'];
    if (raw is List) {
      return raw
          .whereType<Map<String, dynamic>>()
          .map(AnnouncementModel.fromJson)
          .toList();
    }
    return [];
  }

  Future<void> markAsRead(int id) async {
    await _api.post(ApiConstants.notificationRead(id));
  }

  Future<void> markAllAsRead() async {
    await _api.post(ApiConstants.notificationsReadAll);
  }
}
