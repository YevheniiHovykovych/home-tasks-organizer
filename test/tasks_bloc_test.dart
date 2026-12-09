import 'package:flutter_test/flutter_test.dart';
import 'package:home_tasks_organizer/core/utils/load_status.dart';
import 'package:home_tasks_organizer/data/models/task.dart';
import 'package:home_tasks_organizer/data/repositories/task_repository.dart';
import 'package:home_tasks_organizer/features/tasks/bloc/tasks_bloc.dart';
import 'package:home_tasks_organizer/features/tasks/bloc/tasks_event.dart';
import 'package:home_tasks_organizer/features/tasks/bloc/tasks_state.dart';

import 'support/fakes.dart';

void main() {
  late MemoryJsonStorage storage;
  late TasksBloc bloc;

  setUp(() {
    storage = MemoryJsonStorage();
    bloc = TasksBloc(LocalTaskRepository(storage));
  });

  tearDown(() => bloc.close());

  /// Надсилає подію й чекає на стан, що задовольняє умову.
  Future<TasksState> dispatch(
    TasksEvent event,
    bool Function(TasksState state) done,
  ) {
    final result = bloc.stream.firstWhere(done);
    bloc.add(event);
    return result;
  }

  Future<TasksState> load() {
    return dispatch(
      const TasksLoadRequested(userId: 'u1', seedDemo: true),
      (s) => s.status == LoadStatus.ready,
    );
  }

  test('завантаження: loading, потім ready з демо-даними', () async {
    final expectation = expectLater(
      bloc.stream,
      emitsInOrder([
        isA<TasksState>().having((s) => s.status, 'status', LoadStatus.loading),
        isA<TasksState>()
            .having((s) => s.status, 'status', LoadStatus.ready)
            .having((s) => s.tasks.length, 'tasks', 6),
      ]),
    );
    bloc.add(const TasksLoadRequested(userId: 'u1', seedDemo: true));
    await expectation;
  });

  test('створення, редагування, статус і видалення зберігаються', () async {
    await load();
    final task = Task(
      id: 'new',
      title: 'Випрати штори',
      description: '',
      category: 'Прибирання',
      assigneeId: 'u1',
      authorId: 'u1',
      createdAt: DateTime.now(),
      dueDate: DateTime.now().add(const Duration(days: 1)),
    );

    var state = await dispatch(
      TaskAdded(task),
      (s) => s.lastChange?.type == TaskChangeType.created,
    );
    expect(state.tasks.length, 7);

    state = await dispatch(
      TaskUpdated(task.copyWith(title: 'Випрати штори й килим')),
      (s) => s.lastChange?.type == TaskChangeType.updated,
    );
    expect(state.taskById('new')?.title, 'Випрати штори й килим');

    state = await dispatch(
      const TaskStatusChanged(taskId: 'new', status: TaskStatus.done),
      (s) => s.lastChange?.type == TaskChangeType.statusChanged,
    );
    expect(state.taskById('new')?.status, TaskStatus.done);

    // Новий репозиторій на тому самому сховищі бачить зміни.
    final reloaded = await LocalTaskRepository(
      storage,
    ).load('u1', seedDemo: true);
    expect(reloaded.length, 7);

    state = await dispatch(
      const TaskDeleted('new'),
      (s) => s.lastChange?.type == TaskChangeType.deleted,
    );
    expect(state.taskById('new'), isNull);
  });
}
