/// Спосіб сортування списку завдань.
enum TaskSort {
  dueDate('за строком виконання'),
  priority('за пріоритетом');

  const TaskSort(this.label);

  final String label;
}

/// Налаштування застосунку, які зберігаються на пристрої.
class AppSettings {
  const AppSettings({
    this.taskSort = TaskSort.dueDate,
    this.hideCompleted = false,
    this.remindersEnabled = true,
  });

  final TaskSort taskSort;

  /// Не показувати виконані та скасовані завдання у списку.
  final bool hideCompleted;

  /// Показувати нагадування про строки серед сповіщень.
  final bool remindersEnabled;

  AppSettings copyWith({
    TaskSort? taskSort,
    bool? hideCompleted,
    bool? remindersEnabled,
  }) {
    return AppSettings(
      taskSort: taskSort ?? this.taskSort,
      hideCompleted: hideCompleted ?? this.hideCompleted,
      remindersEnabled: remindersEnabled ?? this.remindersEnabled,
    );
  }
}
