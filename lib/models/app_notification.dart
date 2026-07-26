class AppNotification {
  final String id;
  final String title;
  final String body;
  final String? senderId;
  final String? senderName;
  final String type;
  final bool isRead;
  final DateTime createdAt;

  AppNotification({
    required this.id,
    required this.title,
    required this.body,
    required this.type,
    required this.isRead,
    required this.createdAt,
    this.senderId,
    this.senderName,
  });

  factory AppNotification.fromJson(Map<String, dynamic> json) {
    return AppNotification(
      id: json['id'] as String,
      title: json['title'] as String,
      body: json['body'] as String,
      senderId: json['sender_id'] as String?,
      senderName: (json['profiles'] as Map<String, dynamic>?)?['full_name'] as String?,
      type: json['type'] as String,
      isRead: json['is_read'] as bool,
      createdAt: DateTime.parse(json['created_at'] as String).toLocal(),
    );
  }
}
