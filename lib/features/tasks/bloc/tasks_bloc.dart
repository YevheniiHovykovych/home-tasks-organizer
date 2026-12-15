import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/utils/load_status.dart';
import '../../../data/demo_data.dart';
import '../../../data/models/task.dart';
import '../../../data/repositories/task_repository.dart';
import 'tasks_event.dart';
import 'tasks_state.dart';

/// Стежить за списком завдань у базі даних, змінює статус і видаляє.
/// Працює лише з інтерфейсом [TaskRepository].
class TasksBloc extends Bloc<TasksEvent, TasksState> {
  TasksBloc(this._repository) : super(const TasksState()) {
    on<TasksWatchRequested>(_onWatch);
    on<TasksReceived>(_onReceived);
    on<TasksStreamFailed>(_onStreamFailed);
    on<TasksCleared>(_onCleared);
    on<TaskStatusChanged>(_onStatusChange);
    on<TaskDeleted>(_onDelete);
    on<TasksDemoRequested>(_onDemo);
    on<TaskFilterChanged>(
      (event, emit) => emit(state.copyWith(filter: event.filter)),
    );
  }

  final TaskRepository _repository;
  StreamSubscription<List<Task>>? _subscription;
  String? _householdId;

  /// Підписується на завдання домогосподарства. Кожна зміна в базі
  /// надходить у BLoC подією [TasksReceived].
  void _onWatch(TasksWatchRequested event, Emitter<TasksState> emit) {
    final id = event.householdId;
    if (id != null && id == _householdId && _subscription != null) return;
    _stopWatching();
    _householdId = id;
    if (id == null) {
      emit(const TasksState(status: LoadStatus.ready));
      return;
    }
    emit(const TasksState(status: LoadStatus.loading));
    _subscription = _repository
        .watchTasks(id)
        .listen(
          (tasks) => add(TasksReceived(id, tasks)),
          onError: (Object error, StackTrace stackTrace) {
            add(TasksStreamFailed(id, error, stackTrace));
          },
        );
  }

  void _onReceived(TasksReceived event, Emitter<TasksState> emit) {
    // Запізніла подія від попереднього домогосподарства ігнорується.
    if (event.householdId != _householdId) return;
    emit(state.copyWith(status: LoadStatus.ready, tasks: event.tasks));
  }

  void _onStreamFailed(TasksStreamFailed event, Emitter<TasksState> emit) {
    if (event.householdId != _householdId) return;
    _stopWatching();
    addError(event.error, event.stackTrace);
    emit(
      state.copyWith(
        status: LoadStatus.failure,
        errorMessage: 'Не вдалося завантажити завдання',
      ),
    );
  }

  void _onCleared(TasksCleared event, Emitter<TasksState> emit) {
    _stopWatching();
    _householdId = null;
    emit(const TasksState());
  }

  Future<void> _onStatusChange(
    TaskStatusChanged event,
    Emitter<TasksState> emit,
  ) async {
    final task = state.taskById(event.taskId);
    final householdId = _householdId;
    if (task == null || householdId == null || task.status == event.status) {
      return;
    }
    final updated = task.copyWith(
      status: event.status,
      statusChangedAt: DateTime.now(),
    );
    await _apply(
      emit,
      () => _repository.updateStatus(householdId, updated),
      change: TaskChange(TaskChangeType.statusChanged, updated),
    );
  }

  Future<void> _onDelete(TaskDeleted event, Emitter<TasksState> emit) async {
    final task = state.taskById(event.taskId);
    final householdId = _householdId;
    if (task == null || householdId == null) return;
    await _apply(
      emit,
      () => _repository.delete(householdId, event.taskId),
      change: TaskChange(TaskChangeType.deleted, task),
    );
  }

  Future<void> _onDemo(
    TasksDemoRequested event,
    Emitter<TasksState> emit,
  ) async {
    final householdId = _householdId;
    if (householdId == null) return;
    final tasks = DemoData.tasks(
      userId: event.userId,
      memberIds: event.memberIds,
    );
    await _apply(emit, () => _repository.addAll(householdId, tasks));
  }

  /// Спільна частина операцій запису. Новий список окремо не публікується:
  /// він надійде з потоку репозиторію.
  Future<void> _apply(
    Emitter<TasksState> emit,
    Future<void> Function() operation, {
    TaskChange? change,
  }) async {
    try {
      await operation();
      if (change != null) emit(state.copyWith(lastChange: change));
    } catch (error, stackTrace) {
      addError(error, stackTrace);
      emit(state.copyWith(errorMessage: 'Не вдалося зберегти зміни'));
    }
  }

  void _stopWatching() {
    _subscription?.cancel();
    _subscription = null;
  }

  @override
  Future<void> close() {
    _stopWatching();
    return super.close();
  }
}
