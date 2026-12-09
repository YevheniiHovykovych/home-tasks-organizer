import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/utils/id_generator.dart';
import '../../../core/utils/load_status.dart';
import '../../../data/models/app_notification.dart';
import '../../../data/repositories/notification_repository.dart';

/// Незмінний стан історії сповіщень (найновіші — першими).
final class NotificationsState {
  const NotificationsState({
    this.status = LoadStatus.initial,
    this.items = const [],
  });

  final LoadStatus status;
  final List<AppNotification> items;

  /// Сповіщення з урахуванням налаштування нагадувань.
  List<AppNotification> visible({required bool remindersEnabled}) {
    if (remindersEnabled) return items;
    return [
      for (final item in items)
        if (item.type != NotificationType.deadline) item,
    ];
  }

  int unreadCount({required bool remindersEnabled}) {
    return visible(
      remindersEnabled: remindersEnabled,
    ).where((item) => !item.isRead).length;
  }

  @override
  String toString() {
    return 'NotificationsState(status: ${status.name}, '
        'items: ${items.length})';
  }
}

/// Завантажує сповіщення, додає нові, позначає прочитаними, видаляє.
class NotificationsCubit extends Cubit<NotificationsState> {
  NotificationsCubit(this._repository) : super(const NotificationsState());

  final NotificationRepository _repository;

  Future<void> load(String userId, {required bool seedDemo}) async {
    emit(const NotificationsState(status: LoadStatus.loading));
    try {
      final items = await _repository.load(userId, seedDemo: seedDemo);
      emit(NotificationsState(status: LoadStatus.ready, items: items));
    } catch (error, stackTrace) {
      addError(error, stackTrace);
      emit(const NotificationsState(status: LoadStatus.failure));
    }
  }

  void clear() => emit(const NotificationsState());

  Future<void> add({
    required NotificationType type,
    required String message,
    String? taskId,
  }) {
    final notification = AppNotification(
      id: newId(),
      type: type,
      message: message,
      createdAt: DateTime.now(),
      taskId: taskId,
    );
    return _replace([notification, ...state.items]);
  }

  Future<void> markRead(String id) {
    return _replace([
      for (final item in state.items) item.id == id ? item.asRead() : item,
    ]);
  }

  Future<void> markAllRead() {
    return _replace([for (final item in state.items) item.asRead()]);
  }

  Future<void> delete(String id) {
    return _replace([
      for (final item in state.items)
        if (item.id != id) item,
    ]);
  }

  /// Прибирає сповіщення про видалене завдання.
  Future<void> removeForTask(String taskId) {
    return _replace([
      for (final item in state.items)
        if (item.taskId != taskId) item,
    ]);
  }

  /// Очищає історію після зміни домогосподарства.
  Future<void> reset() => _replace(const []);

  /// Спершу публікує новий стан (інтерфейс реагує миттєво — це важливо
  /// для змахування `Dismissible`), потім зберігає на пристрій.
  Future<void> _replace(List<AppNotification> items) async {
    if (state.status != LoadStatus.ready) return;
    emit(NotificationsState(status: LoadStatus.ready, items: items));
    try {
      await _repository.save(items);
    } catch (error, stackTrace) {
      addError(error, stackTrace);
    }
  }
}
