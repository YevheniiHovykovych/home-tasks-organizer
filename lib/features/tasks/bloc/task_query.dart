import '../../../data/models/app_settings.dart';
import '../../../data/models/task.dart';
import 'task_filter.dart';

/// Відбирає та сортує завдання для показу.
///
/// Чиста функція без стану: однакові аргументи дають однаковий результат,
/// тому її легко тестувати.
List<Task> queryTasks(
  List<Task> tasks, {
  required String currentUserId,
  TaskFilter filter = const TaskFilter(),
  TaskSort sort = TaskSort.dueDate,
  bool hideCompleted = false,
  DateTime? now,
}) {
  final moment = now ?? DateTime.now();
  final query = filter.query.trim().toLowerCase();

  final result = tasks.where((task) {
    final status = task.statusAt(moment);
    // Явно вибраний статус важливіший за налаштування приховування.
    if (hideCompleted && filter.status == null && task.isClosed) return false;
    if (filter.onlyMine && task.assigneeId != currentUserId) return false;
    if (filter.status != null && status != filter.status) return false;
    if (filter.assigneeId != null && task.assigneeId != filter.assigneeId) {
      return false;
    }
    if (filter.category != null && task.category != filter.category) {
      return false;
    }
    return query.isEmpty || task.title.toLowerCase().contains(query);
  }).toList();

  result.sort(
    (a, b) => switch (sort) {
      TaskSort.dueDate => a.dueDate.compareTo(b.dueDate),
      TaskSort.priority => _compareByPriority(a, b),
    },
  );
  return result;
}

/// Спочатку високий пріоритет; за однакового — раніший строк.
int _compareByPriority(Task a, Task b) {
  final byPriority = b.priority.index.compareTo(a.priority.index);
  return byPriority != 0 ? byPriority : a.dueDate.compareTo(b.dueDate);
}
