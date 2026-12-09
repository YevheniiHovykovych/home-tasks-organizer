/// Тип сповіщення застосунку.
enum NotificationType { deadline, assigned, statusChanged }

/// Сповіщення в історії застосунку.
///
/// Назва `AppNotification`, бо `Notification` уже є класом Flutter.
class AppNotification {
  const AppNotification({
    required this.id,
    required this.type,
    required this.message,
    required this.createdAt,
    this.taskId,
    this.isRead = false,
  });

  factory AppNotification.fromJson(Map<String, dynamic> json) {
    return AppNotification(
      id: json['id'] as String,
      type: NotificationType.values.byName(json['type'] as String),
      message: json['message'] as String,
      createdAt: DateTime.parse(json['createdAt'] as String),
      taskId: json['taskId'] as String?,
      isRead: json['isRead'] as bool? ?? false,
    );
  }

  final String id;
  final NotificationType type;
  final String message;
  final DateTime createdAt;

  /// Пов'язане завдання, яке відкривається натисканням на сповіщення.
  final String? taskId;
  final bool isRead;

  AppNotification asRead() {
    return AppNotification(
      id: id,
      type: type,
      message: message,
      createdAt: createdAt,
      taskId: taskId,
      isRead: true,
    );
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'type': type.name,
    'message': message,
    'createdAt': createdAt.toIso8601String(),
    'taskId': taskId,
    'isRead': isRead,
  };
}
