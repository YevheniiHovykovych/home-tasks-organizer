import 'package:flutter_test/flutter_test.dart';
import 'package:home_tasks_organizer/data/models/app_settings.dart';
import 'package:home_tasks_organizer/data/models/task.dart';
import 'package:home_tasks_organizer/features/tasks/bloc/task_filter.dart';
import 'package:home_tasks_organizer/features/tasks/bloc/task_query.dart';

void main() {
  final now = DateTime(2026, 12, 1, 12);

  Task task(
    String id, {
    required int hours,
    TaskStatus status = TaskStatus.planned,
    TaskPriority priority = TaskPriority.medium,
    String assigneeId = 'u1',
    String category = 'Кухня',
  }) {
    return Task(
      id: id,
      title: 'Завдання $id',
      description: '',
      category: category,
      assigneeId: assigneeId,
      authorId: 'u1',
      createdAt: now,
      dueDate: now.add(Duration(hours: hours)),
      status: status,
      priority: priority,
    );
  }

  final tasks = [
    task('a', hours: 10, priority: TaskPriority.low),
    task('b', hours: -5, assigneeId: 'u2'),
    task('c', hours: 2, priority: TaskPriority.high, category: 'Покупки'),
    task('d', hours: 20, status: TaskStatus.done),
  ];

  List<String> ids(List<Task> list) => [for (final item in list) item.id];

  List<String> query({
    TaskFilter filter = const TaskFilter(),
    TaskSort sort = TaskSort.dueDate,
    bool hideCompleted = false,
  }) {
    return ids(
      queryTasks(
        tasks,
        currentUserId: 'u1',
        filter: filter,
        sort: sort,
        hideCompleted: hideCompleted,
        now: now,
      ),
    );
  }

  test('незавершене завдання з минулим строком прострочене', () {
    expect(tasks[1].statusAt(now), TaskStatus.overdue);
    expect(tasks[3].statusAt(now), TaskStatus.done);
  });

  test('сортування за строком і за пріоритетом', () {
    expect(query(), ['b', 'c', 'a', 'd']);
    expect(query(sort: TaskSort.priority), ['c', 'b', 'd', 'a']);
  });

  test('фільтри: мої, статус, виконавець, категорія, пошук', () {
    expect(query(filter: const TaskFilter(onlyMine: true)), ['c', 'a', 'd']);
    expect(
      query(filter: const TaskFilter(status: TaskStatus.overdue)),
      ['b'],
    );
    expect(query(filter: const TaskFilter(assigneeId: 'u2')), ['b']);
    expect(query(filter: const TaskFilter(category: 'Покупки')), ['c']);
    expect(query(filter: const TaskFilter(query: 'ня a')), ['a']);
  });

  test('приховування виконаних не заважає фільтру «Виконано»', () {
    expect(query(hideCompleted: true), ['b', 'c', 'a']);
    expect(
      query(
        filter: const TaskFilter(status: TaskStatus.done),
        hideCompleted: true,
      ),
      ['d'],
    );
  });
}
