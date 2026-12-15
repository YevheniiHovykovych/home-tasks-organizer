import '../../../data/models/task.dart';
import 'task_filter.dart';

/// Події списку завдань.
sealed class TasksEvent {
  const TasksEvent();
}

/// Стежити за завданнями домогосподарства (`null` — його немає).
final class TasksWatchRequested extends TasksEvent {
  const TasksWatchRequested(this.householdId);

  final String? householdId;
}

/// Внутрішня подія: із бази надійшов новий список завдань.
final class TasksReceived extends TasksEvent {
  const TasksReceived(this.householdId, this.tasks);

  final String householdId;
  final List<Task> tasks;
}

/// Внутрішня подія: потік завдань завершився помилкою.
final class TasksStreamFailed extends TasksEvent {
  const TasksStreamFailed(this.householdId, this.error, this.stackTrace);

  final String householdId;
  final Object error;
  final StackTrace stackTrace;
}

/// Вихід з акаунта: прибрати завдання з пам'яті.
final class TasksCleared extends TasksEvent {
  const TasksCleared();
}

final class TaskStatusChanged extends TasksEvent {
  const TaskStatusChanged({required this.taskId, required this.status});

  final String taskId;
  final TaskStatus status;
}

final class TaskDeleted extends TasksEvent {
  const TaskDeleted(this.taskId);

  final String taskId;
}

/// Додати приклади завдань у порожнє домогосподарство.
final class TasksDemoRequested extends TasksEvent {
  const TasksDemoRequested({required this.userId, required this.memberIds});

  final String userId;
  final List<String> memberIds;
}

final class TaskFilterChanged extends TasksEvent {
  const TaskFilterChanged(this.filter);

  final TaskFilter filter;
}
