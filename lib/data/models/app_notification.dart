/// Тип сповіщення застосунку.
enum NotificationType { deadline, assigned, statusChanged }

/// Сповіщення в історії користувача
/// (документ `users/{uid}/notifications/{id}`).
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
    this.isDeleted = false,
    this.senderId = '',
    this.householdId,
  });

  factory AppNotification.fromMap(String id, Map<String, dynamic> map) {
    return AppNotification(
      id: id,
      type:
          NotificationType.values.asNameMap()[map['type']] ??
          NotificationType.statusChanged,
      message: map['message'] as String? ?? '',
      createdAt: map['createdAt'] as DateTime? ?? DateTime.now(),
      taskId: map['taskId'] as String?,
      isRead: map['isRead'] as bool? ?? false,
      isDeleted: map['isDeleted'] as bool? ?? false,
      senderId: map['senderId'] as String? ?? '',
      householdId: map['householdId'] as String?,
    );
  }

  final String id;
  final NotificationType type;
  final String message;
  final DateTime createdAt;

  /// Пов'язане завдання, яке відкривається натисканням на сповіщення.
  final String? taskId;
  final bool isRead;

  /// Видалене нагадування лише приховується, щоб не створити його вдруге.
  final bool isDeleted;

  /// Хто надіслав сповіщення (перевіряється правилами доступу).
  final String senderId;

  /// Домогосподарство, у межах якого надіслано сповіщення.
  final String? householdId;

  AppNotification asRead() {
    return AppNotification(
      id: id,
      type: type,
      message: message,
      createdAt: createdAt,
      taskId: taskId,
      isRead: true,
      isDeleted: isDeleted,
      senderId: senderId,
      householdId: householdId,
    );
  }

  Map<String, dynamic> toMap() => {
    'type': type.name,
    'message': message,
    'createdAt': createdAt,
    'taskId': taskId,
    'isRead': isRead,
    'isDeleted': isDeleted,
    'senderId': senderId,
    'householdId': householdId,
  };
}
