import '../demo_data.dart';
import '../models/app_notification.dart';
import '../storage/json_storage.dart';
import '../storage/local_list_store.dart';

/// Історія сповіщень користувача.
abstract interface class NotificationRepository {
  Future<List<AppNotification>> load(String userId, {required bool seedDemo});

  /// Замінює збережений список сповіщень.
  Future<List<AppNotification>> save(List<AppNotification> notifications);
}

/// Зберігає сповіщення на пристрої у файлі `<uid>_notifications.json`.
class LocalNotificationRepository implements NotificationRepository {
  LocalNotificationRepository(JsonStorage storage, {ErrorReporter? reportError})
    : _store = LocalListStore<AppNotification>(
        storage: storage,
        name: 'notifications',
        fromJson: AppNotification.fromJson,
        toJson: (notification) => notification.toJson(),
        reportError: reportError,
      );

  final LocalListStore<AppNotification> _store;

  @override
  Future<List<AppNotification>> load(String userId, {required bool seedDemo}) {
    return _store.load(
      userId,
      seed: () => seedDemo ? DemoData.notifications() : <AppNotification>[],
    );
  }

  @override
  Future<List<AppNotification>> save(List<AppNotification> notifications) {
    return _store.save(notifications);
  }
}
