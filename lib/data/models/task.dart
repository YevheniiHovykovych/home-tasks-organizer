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
    this.photoUrl,
    this.statusChangedAt,
  });

  /// Відновлює завдання з документа бази даних. Ідентифікатор [id] —
  /// це назва документа, тому серед полів його немає. Дати вже перетворені
  /// репозиторієм із `Timestamp` на [DateTime].
  factory Task.fromMap(String id, Map<String, dynamic> map) {
    return Task(
      id: id,
      title: map['title'] as String? ?? '',
      description: map['description'] as String? ?? '',
      category: map['category'] as String? ?? '',
      assigneeId: map['assigneeId'] as String? ?? '',
      authorId: map['authorId'] as String? ?? '',
      createdAt: map['createdAt'] as DateTime? ?? DateTime.now(),
      dueDate: map['dueDate'] as DateTime? ?? DateTime.now(),
      status:
          TaskStatus.values.asNameMap()[map['status']] ?? TaskStatus.planned,
      priority:
          TaskPriority.values.asNameMap()[map['priority']] ??
          TaskPriority.medium,
      repeat: TaskRepeat.values.asNameMap()[map['repeat']] ?? TaskRepeat.none,
      photoUrl: map['photoUrl'] as String?,
      statusChangedAt: map['statusChangedAt'] as DateTime?,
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

  /// Фото-підтвердження виконання: посилання на файл у хмарному сховищі.
  final String? photoUrl;

  /// Коли востаннє змінювали статус.
  final DateTime? statusChangedAt;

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
    String? id,
    String? title,
    String? description,
    String? category,
    String? assigneeId,
    DateTime? dueDate,
    TaskStatus? status,
    TaskPriority? priority,
    TaskRepeat? repeat,
    String? photoUrl,
    DateTime? statusChangedAt,
  }) {
    return Task(
      id: id ?? this.id,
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
      photoUrl: photoUrl ?? this.photoUrl,
      statusChangedAt: statusChangedAt ?? this.statusChangedAt,
    );
  }

  /// Поля документа бази даних.
  Map<String, dynamic> toMap() => {
    'title': title,
    'description': description,
    'category': category,
    'assigneeId': assigneeId,
    'authorId': authorId,
    'createdAt': createdAt,
    'dueDate': dueDate,
    'status': status.name,
    'priority': priority.name,
    'repeat': repeat.name,
    'photoUrl': photoUrl,
    'statusChangedAt': statusChangedAt,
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
