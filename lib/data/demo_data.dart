import 'models/task.dart';

/// Довідкові дані та приклади завдань для порожнього домогосподарства.
class DemoData {
  DemoData._();

  static const List<String> categories = [
    'Кухня',
    'Прибирання',
    'Покупки',
    'Рослини',
    'Ремонт',
  ];

  /// Шість прикладів, виконавці яких чергуються серед [memberIds]. Автором
  /// є [userId]: правила доступу дозволяють створювати завдання лише від
  /// свого імені.
  static List<Task> tasks({
    required String userId,
    required List<String> memberIds,
  }) {
    final members = memberIds.isEmpty ? [userId] : memberIds;
    String member(int index) => members[index % members.length];

    Task task({
      required String title,
      required String description,
      required String category,
      required String assigneeId,
      required int hours,
      TaskStatus status = TaskStatus.planned,
      TaskPriority priority = TaskPriority.medium,
      TaskRepeat repeat = TaskRepeat.none,
    }) {
      return Task(
        id: '',
        title: title,
        description: description,
        category: category,
        assigneeId: assigneeId,
        authorId: userId,
        createdAt: _inHours(-48),
        dueDate: _inHours(hours),
        status: status,
        priority: priority,
        repeat: repeat,
      );
    }

    return [
      task(
        title: 'Помити посуд',
        description: 'Після вечері помити весь посуд і витерти стіл.',
        category: 'Кухня',
        assigneeId: member(0),
        hours: 3,
        repeat: TaskRepeat.daily,
      ),
      task(
        title: 'Винести сміття',
        description: 'Винести пакети з кухні та з ванної кімнати.',
        category: 'Прибирання',
        assigneeId: member(1),
        hours: 5,
        status: TaskStatus.inProgress,
      ),
      task(
        title: 'Прибрати кухню',
        description: 'Протерти поверхні, плиту та підлогу.',
        category: 'Кухня',
        assigneeId: member(2),
        hours: -20,
        priority: TaskPriority.high,
      ),
      task(
        title: 'Полити квіти',
        description: 'Полити кімнатні рослини у вітальні.',
        category: 'Рослини',
        assigneeId: member(1),
        hours: 24,
        status: TaskStatus.done,
        priority: TaskPriority.low,
        repeat: TaskRepeat.weekly,
      ),
      task(
        title: 'Скласти білизну',
        description: 'Розкласти випрану білизну по шафах.',
        category: 'Прибирання',
        assigneeId: userId,
        hours: 28,
      ),
      task(
        title: 'Купити продукти',
        description: 'Хліб, молоко, овочі та засіб для миття посуду.',
        category: 'Покупки',
        assigneeId: userId,
        hours: 50,
        priority: TaskPriority.high,
      ),
    ];
  }

  /// Час відносно поточного, округлений до години.
  static DateTime _inHours(int hours) {
    final now = DateTime.now();
    return DateTime(now.year, now.month, now.day, now.hour + hours);
  }
}
