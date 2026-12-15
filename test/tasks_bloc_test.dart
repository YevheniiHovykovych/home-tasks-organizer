import 'package:flutter_test/flutter_test.dart';
import 'package:home_tasks_organizer/core/utils/load_status.dart';
import 'package:home_tasks_organizer/data/models/task.dart';
import 'package:home_tasks_organizer/features/tasks/bloc/tasks_bloc.dart';
import 'package:home_tasks_organizer/features/tasks/bloc/tasks_event.dart';
import 'package:home_tasks_organizer/features/tasks/bloc/tasks_state.dart';

import 'support/fakes.dart';

Task sampleTask() => Task(
  id: '',
  title: 'Випрати штори',
  description: '',
  category: 'Прибирання',
  assigneeId: 'u1',
  authorId: 'u1',
  createdAt: DateTime.now(),
  dueDate: DateTime.now().add(const Duration(days: 1)),
);

void main() {
  late FakeTaskRepository repository;
  late TasksBloc bloc;

  setUp(() {
    repository = FakeTaskRepository();
    bloc = TasksBloc(repository);
  });

  tearDown(() => bloc.close());

  test('підписка: loading, потім ready зі списком із репозиторію', () async {
    await repository.add('h1', sampleTask());
    final expectation = expectLater(
      bloc.stream,
      emitsInOrder([
        isA<TasksState>().having((s) => s.status, 'status', LoadStatus.loading),
        isA<TasksState>()
            .having((s) => s.status, 'status', LoadStatus.ready)
            .having((s) => s.tasks.length, 'tasks', 1),
      ]),
    );
    bloc.add(const TasksWatchRequested('h1'));
    await expectation;
  });

  test('зміна в базі надходить у стан без повторного запиту', () async {
    bloc.add(const TasksWatchRequested('h1'));
    await bloc.stream.firstWhere((s) => s.status == LoadStatus.ready);

    final updated = bloc.stream.firstWhere((s) => s.tasks.length == 1);
    await repository.add('h1', sampleTask());
    expect((await updated).tasks.single.title, 'Випрати штори');
  });

  test('зміна статусу та видалення', () async {
    final task = await repository.add('h1', sampleTask());
    bloc.add(const TasksWatchRequested('h1'));
    await bloc.stream.firstWhere((s) => s.tasks.length == 1);

    final statusSaved = bloc.stream.firstWhere(
      (s) => s.taskById(task.id)?.status == TaskStatus.done,
    );
    final statusReported = bloc.stream.firstWhere(
      (s) => s.lastChange?.type == TaskChangeType.statusChanged,
    );
    bloc.add(TaskStatusChanged(taskId: task.id, status: TaskStatus.done));
    await statusReported;
    final state = await statusSaved;
    expect(state.taskById(task.id)?.statusChangedAt, isNotNull);

    final deleted = bloc.stream.firstWhere((s) => s.tasks.isEmpty);
    bloc.add(TaskDeleted(task.id));
    await deleted;
    expect(repository.tasksOf('h1'), isEmpty);
  });

  test('приклади завдань розподіляються між учасниками', () async {
    bloc.add(const TasksWatchRequested('h1'));
    await bloc.stream.firstWhere((s) => s.status == LoadStatus.ready);

    final filled = bloc.stream.firstWhere((s) => s.tasks.length == 6);
    bloc.add(const TasksDemoRequested(userId: 'u1', memberIds: ['u1', 'u2']));
    final state = await filled;
    expect(state.tasks.map((t) => t.assigneeId).toSet(), {'u1', 'u2'});
    expect(state.tasks.every((t) => t.authorId == 'u1'), isTrue);
  });

  test('без домогосподарства список порожній і готовий', () async {
    final ready = bloc.stream.firstWhere((s) => s.status == LoadStatus.ready);
    bloc.add(const TasksWatchRequested(null));
    expect((await ready).tasks, isEmpty);
  });
}
