import '../models/app_notification.dart';

/// Історія сповіщень користувача.
abstract interface class NotificationRepository {
  /// Усі сповіщення (разом із прихованими), найновіші — першими.
  Stream<List<AppNotification>> watch(String userId);

  /// Записує сповіщення в історію користувача [userId] (свою чи іншого
  /// учасника домогосподарства).
  Future<void> send(String userId, AppNotification notification);

  Future<void> markRead(String userId, String id);

  Future<void> markAllRead(String userId, List<String> ids);

  Future<void> delete(String userId, AppNotification notification);

  Future<void> deleteForTask(String userId, String taskId);

  Future<void> deleteAll(String userId);
}
