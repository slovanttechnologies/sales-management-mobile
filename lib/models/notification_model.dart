class NotificationModel {
  final int id;
  final String title;
  final String message;
  final String type;
  final bool isRead;
  final String createdAt;

  const NotificationModel({
    required this.id,
    required this.title,
    required this.message,
    required this.type,
    required this.isRead,
    required this.createdAt,
  });

  factory NotificationModel.fromJson(Map<String, dynamic> json) {
    return NotificationModel(
      id: _toInt(json['id']),
      title: (json['title'] ?? 'Notification').toString(),
      message: (json['message'] ?? json['body'] ?? '').toString(),
      type: (json['type'] ?? 'info').toString(),
      isRead: json['is_read'] == true || json['isRead'] == true,
      createdAt: (json['created_at'] ?? json['createdAt'] ?? '').toString(),
    );
  }
}

class AnnouncementModel {
  final int id;
  final String title;
  final String content;
  final String? priority;
  final String createdAt;

  const AnnouncementModel({
    required this.id,
    required this.title,
    required this.content,
    this.priority,
    required this.createdAt,
  });

  factory AnnouncementModel.fromJson(Map<String, dynamic> json) {
    return AnnouncementModel(
      id: _toInt(json['id']),
      title: (json['title'] ?? '').toString(),
      content: (json['content'] ?? json['message'] ?? json['description'] ?? '').toString(),
      priority: json['priority']?.toString(),
      createdAt: (json['created_at'] ?? json['published_at'] ?? '').toString(),
    );
  }
}

int _toInt(dynamic v) =>
    v is int ? v : (v is num ? v.toInt() : int.tryParse('$v') ?? 0);
