import '../../../data/models/task.dart';
import 'task_filter.dart';

/// Події списку завдань.
sealed class TasksEvent {
  const TasksEvent();
}

final class TasksLoadRequested extends TasksEvent {
  const TasksLoadRequested({required this.userId, required this.seedDemo});

  final String userId;
  final bool seedDemo;
}

/// Вихід з акаунта: прибрати завдання з пам'яті.
final class TasksCleared extends TasksEvent {
  const TasksCleared();
}

/// Домогосподарство змінилося: замінити список завдань.
final class TasksReseeded extends TasksEvent {
  const TasksReseeded({required this.seedDemo});

  final bool seedDemo;
}

final class TaskAdded extends TasksEvent {
  const TaskAdded(this.task);

  final Task task;
}

final class TaskUpdated extends TasksEvent {
  const TaskUpdated(this.task);

  final Task task;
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

final class TaskFilterChanged extends TasksEvent {
  const TaskFilterChanged(this.filter);

  final TaskFilter filter;
}
