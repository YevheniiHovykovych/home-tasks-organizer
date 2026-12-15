import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../data/models/task.dart';
import '../../../data/repositories/task_repository.dart';

/// Події створення завдання.
sealed class CreateTaskEvent {
  const CreateTaskEvent();
}

final class CreateTaskSubmitted extends CreateTaskEvent {
  const CreateTaskSubmitted({required this.householdId, required this.task});

  final String householdId;
  final Task task;
}

/// Стани створення: очікування → запис → успіх або помилка.
sealed class CreateTaskState {
  const CreateTaskState();
}

final class CreateTaskInitialState extends CreateTaskState {
  const CreateTaskInitialState();
}

final class TaskCreatingState extends CreateTaskState {
  const TaskCreatingState();
}

final class TaskCreateSuccessState extends CreateTaskState {
  const TaskCreateSuccessState(this.task);

  /// Збережене завдання з присвоєним ідентифікатором.
  final Task task;
}

final class TaskCreateErrorState extends CreateTaskState {
  const TaskCreateErrorState(this.message);

  final String message;
}

/// Керує створенням нового завдання на екрані «Нове завдання».
class CreateTaskBloc extends Bloc<CreateTaskEvent, CreateTaskState> {
  CreateTaskBloc(this._repository) : super(const CreateTaskInitialState()) {
    on<CreateTaskSubmitted>(_onSubmitted);
  }

  final TaskRepository _repository;

  Future<void> _onSubmitted(
    CreateTaskSubmitted event,
    Emitter<CreateTaskState> emit,
  ) async {
    // Повторне натискання «Зберегти» не створює дубліката.
    if (state is TaskCreatingState) return;
    emit(const TaskCreatingState());
    try {
      final task = await _repository.add(event.householdId, event.task);
      emit(TaskCreateSuccessState(task));
    } catch (error, stackTrace) {
      addError(error, stackTrace);
      emit(const TaskCreateErrorState('Не вдалося створити завдання'));
    }
  }
}
