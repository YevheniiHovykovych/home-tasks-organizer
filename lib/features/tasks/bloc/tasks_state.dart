import '../../../core/utils/load_status.dart';
import '../../../data/models/task.dart';
import 'task_filter.dart';

/// Що саме щойно змінилося (для повідомлень і сповіщень).
enum TaskChangeType { created, updated, statusChanged, deleted }

class TaskChange {
  const TaskChange(this.type, this.task, {this.previous});

  final TaskChangeType type;
  final Task task;

  /// Завдання до зміни (для редагування).
  final Task? previous;
}

/// Незмінний стан списку завдань.
final class TasksState {
  const TasksState({
    this.status = LoadStatus.initial,
    this.tasks = const [],
    this.filter = const TaskFilter(),
    this.errorMessage,
    this.lastChange,
  });

  final LoadStatus status;
  final List<Task> tasks;
  final TaskFilter filter;
  final String? errorMessage;
  final TaskChange? lastChange;

  /// Статистика для головного екрана.
  int countByStatus(TaskStatus status) {
    return tasks.where((task) => task.effectiveStatus == status).length;
  }

  int get activeCount {
    return countByStatus(TaskStatus.planned) +
        countByStatus(TaskStatus.inProgress);
  }

  Task? taskById(String taskId) {
    for (final task in tasks) {
      if (task.id == taskId) return task;
    }
    return null;
  }

  /// [errorMessage] і [lastChange] одноразові: без аргументу очищаються.
  TasksState copyWith({
    LoadStatus? status,
    List<Task>? tasks,
    TaskFilter? filter,
    String? errorMessage,
    TaskChange? lastChange,
  }) {
    return TasksState(
      status: status ?? this.status,
      tasks: tasks ?? this.tasks,
      filter: filter ?? this.filter,
      errorMessage: errorMessage,
      lastChange: lastChange,
    );
  }

  @override
  String toString() {
    return 'TasksState(status: ${status.name}, tasks: ${tasks.length}, '
        'error: $errorMessage)';
  }
}
