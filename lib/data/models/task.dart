import '../../core/utils/formatters.dart';

/// Статус виконання побутового завдання.
enum TaskStatus {
  planned('Заплановано'),
  inProgress('Виконується'),
  done('Виконано'),
  overdue('Прострочено'),
  cancelled('Скасовано');

  const TaskStatus(this.label);

  final String label;

  /// Статуси, які користувач вибирає вручну. «Прострочено» застосунок
  /// визначає сам за строком виконання.
  static const List<TaskStatus> selectable = [
    planned,
    inProgress,
    done,
    cancelled,
  ];
}

/// Пріоритет завдання. Порядок значень використовується під час сортування.
enum TaskPriority {
  low('Низький'),
  medium('Середній'),
  high('Високий');

  const TaskPriority(this.label);

  final String label;
}

/// Періодичність повторення завдання (вікно вибору на формі завдання).
enum TaskRepeat {
  none('Не повторювати'),
  daily('Щодня'),
  everyOtherDay('Через день'),
  weekly('Щотижня'),
  monthly('Щомісяця');

  const TaskRepeat(this.label);

  final String label;
}

/// Модель побутового завдання. Об'єкт незмінний: редагування створює
/// нову копію методом [copyWith].
class Task {
  const Task({
    required this.id,
    required this.title,
    required this.description,
    required this.category,
    required this.assigneeId,
    required this.authorId,
    required this.createdAt,
    required this.dueDate,
    this.status = TaskStatus.planned,
    this.priority = TaskPriority.medium,
    this.repeat = TaskRepeat.none,
  });

  /// Відновлює завдання з JSON локального сховища.
  factory Task.fromJson(Map<String, dynamic> json) {
    return Task(
      id: json['id'] as String,
      title: json['title'] as String,
      description: json['description'] as String,
      category: json['category'] as String,
      assigneeId: json['assigneeId'] as String,
      authorId: json['authorId'] as String,
      createdAt: DateTime.parse(json['createdAt'] as String),
      dueDate: DateTime.parse(json['dueDate'] as String),
      status: TaskStatus.values.byName(json['status'] as String),
      priority: TaskPriority.values.byName(json['priority'] as String),
      repeat: TaskRepeat.values.byName(json['repeat'] as String),
    );
  }

  final String id;
  final String title;
  final String description;
  final String category;
  final String assigneeId;
  final String authorId;
  final DateTime createdAt;
  final DateTime dueDate;

  /// Статус, вибраний користувачем (значення, що зберігається).
  final TaskStatus status;
  final TaskPriority priority;
  final TaskRepeat repeat;

  /// Статус на момент [moment]: незавершене завдання, строк якого минув,
  /// вважається простроченим.
  TaskStatus statusAt(DateTime moment) {
    final isOpen =
        status == TaskStatus.planned || status == TaskStatus.inProgress;
    return isOpen && dueDate.isBefore(moment) ? TaskStatus.overdue : status;
  }

  /// Статус на поточний момент (його показують картки та екрани).
  TaskStatus get effectiveStatus => statusAt(DateTime.now());

  /// Завдання завершене: виконане або скасоване.
  bool get isClosed =>
      status == TaskStatus.done || status == TaskStatus.cancelled;

  Task copyWith({
    String? title,
    String? description,
    String? category,
    String? assigneeId,
    DateTime? dueDate,
    TaskStatus? status,
    TaskPriority? priority,
    TaskRepeat? repeat,
  }) {
    return Task(
      id: id,
      title: title ?? this.title,
      description: description ?? this.description,
      category: category ?? this.category,
      assigneeId: assigneeId ?? this.assigneeId,
      authorId: authorId,
      createdAt: createdAt,
      dueDate: dueDate ?? this.dueDate,
      status: status ?? this.status,
      priority: priority ?? this.priority,
      repeat: repeat ?? this.repeat,
    );
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'title': title,
    'description': description,
    'category': category,
    'assigneeId': assigneeId,
    'authorId': authorId,
    'createdAt': createdAt.toIso8601String(),
    'dueDate': dueDate.toIso8601String(),
    'status': status.name,
    'priority': priority.name,
    'repeat': repeat.name,
  };

  /// Кількість днів від сьогодні до строку (-1 — вчора, 1 — завтра).
  int get _daysFromToday {
    final now = DateTime.now();
    final today = DateTime.utc(now.year, now.month, now.day);
    final due = DateTime.utc(dueDate.year, dueDate.month, dueDate.day);
    return due.difference(today).inDays;
  }

  String get _dayLabel {
    return switch (_daysFromToday) {
      -1 => 'вчора',
      0 => 'сьогодні',
      1 => 'завтра',
      _ => formatDate(dueDate),
    };
  }

  /// Короткий підпис строку для картки: «сьогодні 19:00», «вчора».
  String get dueShort {
    return _daysFromToday == 0
        ? '$_dayLabel ${formatTime(dueDate)}'
        : _dayLabel;
  }

  /// Повний підпис строку для екрана деталей: «сьогодні, 19:00».
  String get dueFull => '$_dayLabel, ${formatTime(dueDate)}';
}
