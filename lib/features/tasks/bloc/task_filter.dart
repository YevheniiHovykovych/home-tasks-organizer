import '../../../data/models/task.dart';

/// Критерії фільтрації списку завдань. `null` означає «будь-яке».
class TaskFilter {
  const TaskFilter({
    this.onlyMine = false,
    this.status,
    this.assigneeId,
    this.category,
    this.query = '',
  });

  final bool onlyMine;
  final TaskStatus? status;
  final String? assigneeId;
  final String? category;

  /// Пошук за назвою.
  final String query;

  /// Жоден фільтр не вибрано (пошук не враховується).
  bool get isClear =>
      !onlyMine && status == null && assigneeId == null && category == null;

  TaskFilter withStatus(TaskStatus? value) {
    return TaskFilter(
      onlyMine: onlyMine,
      status: value,
      assigneeId: assigneeId,
      category: category,
      query: query,
    );
  }

  /// Вибір конкретного виконавця вимикає фільтр «Мої».
  TaskFilter withAssignee(String? value) {
    return TaskFilter(
      status: status,
      assigneeId: value,
      category: category,
      query: query,
    );
  }

  TaskFilter withCategory(String? value) {
    return TaskFilter(
      onlyMine: onlyMine,
      status: status,
      assigneeId: assigneeId,
      category: value,
      query: query,
    );
  }

  /// Фільтр «Мої» замінює вибір конкретного виконавця.
  TaskFilter toggleMine() {
    return TaskFilter(
      onlyMine: !onlyMine,
      status: status,
      category: category,
      query: query,
    );
  }

  TaskFilter withQuery(String value) {
    return TaskFilter(
      onlyMine: onlyMine,
      status: status,
      assigneeId: assigneeId,
      category: category,
      query: value,
    );
  }
}
