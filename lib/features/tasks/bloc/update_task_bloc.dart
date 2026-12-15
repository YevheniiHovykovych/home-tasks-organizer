import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../data/models/picked_photo.dart';
import '../../../data/models/task.dart';
import '../../../data/repositories/media_repository.dart';
import '../../../data/repositories/task_repository.dart';

/// Події редагування наявного завдання.
sealed class UpdateTaskEvent {
  const UpdateTaskEvent();
}

/// Зберегти зміни з форми редагування.
final class UpdateTaskSubmitted extends UpdateTaskEvent {
  const UpdateTaskSubmitted({
    required this.householdId,
    required this.task,
    required this.previous,
  });

  final String householdId;
  final Task task;

  /// Завдання до зміни (щоб помітити зміну виконавця).
  final Task previous;
}

/// Додати фото-підтвердження виконання.
final class TaskPhotoSubmitted extends UpdateTaskEvent {
  const TaskPhotoSubmitted({
    required this.householdId,
    required this.task,
    required this.photo,
  });

  final String householdId;
  final Task task;
  final PickedPhoto photo;
}

/// Стани редагування.
sealed class UpdateTaskState {
  const UpdateTaskState();
}

final class UpdateTaskInitialState extends UpdateTaskState {
  const UpdateTaskInitialState();
}

final class TaskUpdatingState extends UpdateTaskState {
  const TaskUpdatingState();
}

final class TaskUpdateSuccessState extends UpdateTaskState {
  const TaskUpdateSuccessState(this.task, {this.previous});

  final Task task;

  /// `null`, якщо оновлювалося лише фото.
  final Task? previous;
}

final class TaskUpdateErrorState extends UpdateTaskState {
  const TaskUpdateErrorState(this.message);

  final String message;
}

/// Керує редагуванням завдання та завантаженням фото виконання.
class UpdateTaskBloc extends Bloc<UpdateTaskEvent, UpdateTaskState> {
  UpdateTaskBloc(this._tasks, this._media)
    : super(const UpdateTaskInitialState()) {
    on<UpdateTaskSubmitted>(_onSubmitted);
    on<TaskPhotoSubmitted>(_onPhoto);
  }

  final TaskRepository _tasks;
  final MediaRepository _media;

  Future<void> _onSubmitted(
    UpdateTaskSubmitted event,
    Emitter<UpdateTaskState> emit,
  ) async {
    if (state is TaskUpdatingState) return;
    emit(const TaskUpdatingState());
    try {
      await _tasks.update(event.householdId, event.task);
      emit(TaskUpdateSuccessState(event.task, previous: event.previous));
    } catch (error, stackTrace) {
      addError(error, stackTrace);
      emit(const TaskUpdateErrorState('Не вдалося зберегти зміни'));
    }
  }

  /// Два кроки: файл — у хмарне сховище, посилання на нього — у документ
  /// завдання.
  Future<void> _onPhoto(
    TaskPhotoSubmitted event,
    Emitter<UpdateTaskState> emit,
  ) async {
    if (state is TaskUpdatingState) return;
    emit(const TaskUpdatingState());
    try {
      final url = await _media.upload(
        folder: 'tasks/${event.householdId}/${event.task.id}',
        photo: event.photo,
      );
      await _tasks.updatePhoto(event.householdId, event.task.id, url);
      emit(TaskUpdateSuccessState(event.task.copyWith(photoUrl: url)));
    } on MediaException catch (error) {
      emit(TaskUpdateErrorState(error.message));
    } catch (error, stackTrace) {
      addError(error, stackTrace);
      emit(const TaskUpdateErrorState('Не вдалося зберегти фото'));
    }
  }
}
