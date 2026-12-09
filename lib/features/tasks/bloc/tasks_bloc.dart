import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/utils/load_status.dart';
import '../../../data/models/task.dart';
import '../../../data/repositories/task_repository.dart';
import 'tasks_event.dart';
import 'tasks_state.dart';

/// Завантажує список завдань і виконує створення, редагування та
/// видалення. Працює з інтерфейсом [TaskRepository].
class TasksBloc extends Bloc<TasksEvent, TasksState> {
  TasksBloc(this._repository) : super(const TasksState()) {
    on<TasksLoadRequested>(_onLoad);
    on<TasksCleared>((event, emit) => emit(const TasksState()));
    on<TasksReseeded>(_onReseed);
    on<TaskAdded>(_onAdd);
    on<TaskUpdated>(_onUpdate);
    on<TaskStatusChanged>(_onStatusChange);
    on<TaskDeleted>(_onDelete);
    on<TaskFilterChanged>(
      (event, emit) => emit(state.copyWith(filter: event.filter)),
    );
  }

  final TaskRepository _repository;

  Future<void> _onLoad(
    TasksLoadRequested event,
    Emitter<TasksState> emit,
  ) async {
    emit(const TasksState(status: LoadStatus.loading));
    try {
      final tasks = await _repository.load(
        event.userId,
        seedDemo: event.seedDemo,
      );
      emit(state.copyWith(status: LoadStatus.ready, tasks: tasks));
    } catch (error, stackTrace) {
      addError(error, stackTrace);
      emit(
        state.copyWith(
          status: LoadStatus.failure,
          errorMessage: 'Не вдалося завантажити завдання',
        ),
      );
    }
  }

  Future<void> _onReseed(TasksReseeded event, Emitter<TasksState> emit) {
    return _apply(emit, () => _repository.reset(seedDemo: event.seedDemo));
  }

  Future<void> _onAdd(TaskAdded event, Emitter<TasksState> emit) {
    return _apply(
      emit,
      () => _repository.add(event.task),
      change: TaskChange(TaskChangeType.created, event.task),
    );
  }

  Future<void> _onUpdate(TaskUpdated event, Emitter<TasksState> emit) {
    return _apply(
      emit,
      () => _repository.update(event.task),
      change: TaskChange(
        TaskChangeType.updated,
        event.task,
        previous: state.taskById(event.task.id),
      ),
    );
  }

  Future<void> _onStatusChange(
    TaskStatusChanged event,
    Emitter<TasksState> emit,
  ) async {
    final Task? task = state.taskById(event.taskId);
    if (task == null) return;
    final updated = task.copyWith(status: event.status);
    await _apply(
      emit,
      () => _repository.update(updated),
      change: TaskChange(TaskChangeType.statusChanged, updated),
    );
  }

  Future<void> _onDelete(TaskDeleted event, Emitter<TasksState> emit) async {
    final Task? task = state.taskById(event.taskId);
    if (task == null) return;
    await _apply(
      emit,
      () => _repository.delete(event.taskId),
      change: TaskChange(TaskChangeType.deleted, task),
    );
  }

  /// Спільна частина операцій запису: виконати, опублікувати новий
  /// список або повідомлення про помилку.
  Future<void> _apply(
    Emitter<TasksState> emit,
    Future<List<Task>> Function() operation, {
    TaskChange? change,
  }) async {
    try {
      final tasks = await operation();
      emit(
        state.copyWith(
          status: LoadStatus.ready,
          tasks: tasks,
          lastChange: change,
        ),
      );
    } catch (error, stackTrace) {
      addError(error, stackTrace);
      emit(state.copyWith(errorMessage: 'Не вдалося зберегти зміни'));
    }
  }
}
