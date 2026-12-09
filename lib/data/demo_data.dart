import 'models/app_notification.dart';
import 'models/auth_user.dart';
import 'models/household.dart';
import 'models/member.dart';
import 'models/task.dart';

/// Початкові (hardcoded) дані демонстраційного домогосподарства.
///
/// Записуються в локальне сховище під час першого входу; далі застосунок
/// працює вже зі збереженими даними, які користувач може змінювати.
class DemoData {
  DemoData._();

  static const String householdName = 'Дім Ковальських';
  static const String inviteCode = 'A7K9-QX2';

  static const List<String> categories = [
    'Кухня',
    'Прибирання',
    'Покупки',
    'Рослини',
    'Ремонт',
  ];

  static const Member _olena = Member(id: 'demo-olena', name: 'Олена');
  static const Member _bohdan = Member(id: 'demo-bohdan', name: 'Богдан');
  static const Member _iryna = Member(id: 'demo-iryna', name: 'Ірина');

  /// Домогосподарство першого входу: користувач — адміністратор.
  static Household household(AuthUser user) {
    return _household([
      Member(id: user.uid, name: user.shownName, isAdmin: true),
      _olena,
      _bohdan,
      _iryna,
    ]);
  }

  /// Те саме домогосподарство після приєднання за кодом: адміністратором
  /// є Олена, а новий учасник — звичайний.
  static Household joinedHousehold(Member member) {
    return _household([
      _olena.copyWith(isAdmin: true),
      _bohdan,
      _iryna,
      member.copyWith(isAdmin: false),
    ]);
  }

  static Household _household(List<Member> members) {
    return Household(
      id: 'demo-household',
      name: householdName,
      inviteCode: inviteCode,
      createdAt: _inHours(-14 * 24),
      members: members,
    );
  }

  static List<Task> tasks(String userId) {
    return [
      _task(
        id: '1',
        title: 'Помити посуд',
        description: 'Після вечері помити весь посуд і витерти стіл.',
        category: 'Кухня',
        assigneeId: _olena.id,
        dueDate: _inHours(3),
        repeat: TaskRepeat.daily,
      ),
      _task(
        id: '2',
        title: 'Винести сміття',
        description: 'Винести пакети з кухні та з ванної кімнати.',
        category: 'Прибирання',
        assigneeId: _bohdan.id,
        dueDate: _inHours(5),
        status: TaskStatus.inProgress,
      ),
      _task(
        id: '3',
        title: 'Прибрати кухню',
        description: 'Протерти поверхні, плиту та підлогу.',
        category: 'Кухня',
        assigneeId: _iryna.id,
        dueDate: _inHours(-20),
        priority: TaskPriority.high,
      ),
      _task(
        id: '4',
        title: 'Полити квіти',
        description: 'Полити кімнатні рослини у вітальні.',
        category: 'Рослини',
        assigneeId: _olena.id,
        dueDate: _inHours(24),
        status: TaskStatus.done,
        priority: TaskPriority.low,
        repeat: TaskRepeat.weekly,
      ),
      _task(
        id: '5',
        title: 'Скласти білизну',
        description: 'Розкласти випрану білизну по шафах.',
        category: 'Прибирання',
        assigneeId: userId,
        dueDate: _inHours(28),
      ),
      _task(
        id: '6',
        title: 'Купити продукти',
        description: 'Хліб, молоко, овочі та засіб для миття посуду.',
        category: 'Покупки',
        assigneeId: userId,
        dueDate: _inHours(50),
        priority: TaskPriority.high,
      ),
    ];
  }

  static List<AppNotification> notifications() {
    return [
      AppNotification(
        id: 'n1',
        type: NotificationType.deadline,
        message: 'Строк завдання «Помити посуд» спливає сьогодні',
        createdAt: _inHours(-1),
        taskId: '1',
      ),
      AppNotification(
        id: 'n2',
        type: NotificationType.assigned,
        message: 'Вам призначено завдання «Купити продукти»',
        createdAt: _inHours(-6),
        taskId: '6',
      ),
      AppNotification(
        id: 'n3',
        type: NotificationType.statusChanged,
        message: '«Полити квіти»: статус змінено на «Виконано»',
        createdAt: _inHours(-26),
        taskId: '4',
        isRead: true,
      ),
    ];
  }

  static Task _task({
    required String id,
    required String title,
    required String description,
    required String category,
    required String assigneeId,
    required DateTime dueDate,
    TaskStatus status = TaskStatus.planned,
    TaskPriority priority = TaskPriority.medium,
    TaskRepeat repeat = TaskRepeat.none,
  }) {
    return Task(
      id: id,
      title: title,
      description: description,
      category: category,
      assigneeId: assigneeId,
      authorId: _olena.id,
      createdAt: _inHours(-48),
      dueDate: dueDate,
      status: status,
      priority: priority,
      repeat: repeat,
    );
  }

  /// Час відносно поточного, округлений до години.
  static DateTime _inHours(int hours) {
    final now = DateTime.now();
    return DateTime(now.year, now.month, now.day, now.hour + hours);
  }
}
