import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/utils/id_generator.dart';
import '../../../core/utils/load_status.dart';
import '../../../data/models/app_notification.dart';
import '../../../data/models/task.dart';
import '../../../data/repositories/notification_repository.dart';

/// Незмінний стан історії сповіщень (найновіші — першими).
final class NotificationsState {
  const NotificationsState({
    this.status = LoadStatus.initial,
    this.items = const [],
    this.knownIds = const {},
  });

  final LoadStatus status;

  /// Сповіщення без прихованих.
  final List<AppNotification> items;

  /// Ідентифікатори всіх записів (із прихованими), щоб не повторювати
  /// нагадування.
  final Set<String> knownIds;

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

/// Стежить за сповіщеннями в базі, надсилає їх учасникам, позначає
/// прочитаними, видаляє та створює нагадування про строки.
class NotificationsCubit extends Cubit<NotificationsState> {
  NotificationsCubit(this._repository) : super(const NotificationsState());

  /// За скільки до строку з'являється нагадування.
  static const Duration reminderLead = Duration(hours: 24);

  final NotificationRepository _repository;
  StreamSubscription<List<AppNotification>>? _subscription;
  String? _userId;
  final Set<String> _sentReminders = {};

  void watch(String userId) {
    if (_userId == userId && _subscription != null) return;
    _subscription?.cancel();
    _userId = userId;
    _sentReminders.clear();
    emit(const NotificationsState(status: LoadStatus.loading));
    _subscription = _repository
        .watch(userId)
        .listen(
          (all) => emit(
            NotificationsState(
              status: LoadStatus.ready,
              items: [
                for (final item in all)
                  if (!item.isDeleted) item,
              ],
              knownIds: {for (final item in all) item.id},
            ),
          ),
          onError: (Object error, StackTrace stackTrace) {
            addError(error, stackTrace);
            emit(const NotificationsState(status: LoadStatus.failure));
          },
        );
  }

  void clear() {
    _subscription?.cancel();
    _subscription = null;
    _userId = null;
    _sentReminders.clear();
    emit(const NotificationsState());
  }

  /// Записує сповіщення в історію кожного з [recipients].
  Future<void> notify({
    required Iterable<String> recipients,
    required NotificationType type,
    required String message,
    String? taskId,
    String? householdId,
  }) async {
    final sender = _userId;
    if (sender == null) return;
    for (final userId in recipients) {
      final notification = AppNotification(
        id: newId(),
        type: type,
        message: message,
        createdAt: DateTime.now(),
        taskId: taskId,
        senderId: sender,
        householdId: householdId,
      );
      await _safe(() => _repository.send(userId, notification));
    }
  }

  /// Нагадування про власні незавершені завдання, строк яких настане
  /// впродовж [reminderLead].
  Future<void> syncReminders(List<Task> tasks, {DateTime? now}) async {
    final userId = _userId;
    if (userId == null || state.status != LoadStatus.ready) return;
    final moment = now ?? DateTime.now();
    for (final task in tasks) {
      if (task.assigneeId != userId || task.isClosed) continue;
      final left = task.dueDate.difference(moment);
      if (left.isNegative || left > reminderLead) continue;
      // Ідентифікатор залежить від строку: після перенесення строку
      // з'явиться нове нагадування.
      final id = 'deadline_${task.id}_${task.dueDate.millisecondsSinceEpoch}';
      if (state.knownIds.contains(id) || !_sentReminders.add(id)) continue;
      final reminder = AppNotification(
        id: id,
        type: NotificationType.deadline,
        message: 'Строк завдання «${task.title}» спливає ${task.dueShort}',
        createdAt: moment,
        taskId: task.id,
        senderId: userId,
      );
      await _safe(() => _repository.send(userId, reminder));
    }
  }

  Future<void> markRead(String id) async {
    final userId = _userId;
    if (userId == null) return;
    final isUnread = state.items.any((item) => item.id == id && !item.isRead);
    if (isUnread) await _safe(() => _repository.markRead(userId, id));
  }

  Future<void> markAllRead() async {
    final userId = _userId;
    final ids = [
      for (final item in state.items)
        if (!item.isRead) item.id,
    ];
    if (userId == null || ids.isEmpty) return;
    await _safe(() => _repository.markAllRead(userId, ids));
  }

  Future<void> delete(String id) async {
    final userId = _userId;
    final found = state.items.where((item) => item.id == id);
    if (userId == null || found.isEmpty) return;
    final notification = found.first;
    // Спершу прибираємо з екрана: цього вимагає `Dismissible`.
    _show([
      for (final item in state.items)
        if (item.id != id) item,
    ]);
    await _safe(() => _repository.delete(userId, notification));
  }

  /// Прибирає сповіщення про видалене завдання.
  Future<void> removeForTask(String taskId) async {
    final userId = _userId;
    if (userId == null) return;
    await _safe(() => _repository.deleteForTask(userId, taskId));
  }

  /// Очищає історію після виходу з домогосподарства.
  Future<void> deleteAll() async {
    final userId = _userId;
    if (userId == null) return;
    await _safe(() => _repository.deleteAll(userId));
  }

  void _show(List<AppNotification> items) {
    emit(
      NotificationsState(
        status: state.status,
        items: items,
        knownIds: state.knownIds,
      ),
    );
  }

  Future<void> _safe(Future<void> Function() action) async {
    try {
      await action();
    } catch (error, stackTrace) {
      addError(error, stackTrace);
    }
  }

  @override
  Future<void> close() {
    _subscription?.cancel();
    return super.close();
  }
}
