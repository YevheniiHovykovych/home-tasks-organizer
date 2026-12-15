import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:home_tasks_organizer/data/models/picked_photo.dart';
import 'package:home_tasks_organizer/data/models/task.dart';
import 'package:home_tasks_organizer/data/repositories/media_repository.dart';
import 'package:home_tasks_organizer/features/tasks/bloc/create_task_bloc.dart';
import 'package:home_tasks_organizer/features/tasks/bloc/update_task_bloc.dart';

import 'support/fakes.dart';

Task sampleTask() => Task(
  id: '',
  title: 'Полити квіти',
  description: '',
  category: 'Рослини',
  assigneeId: 'u1',
  authorId: 'u1',
  createdAt: DateTime.now(),
  dueDate: DateTime.now().add(const Duration(days: 1)),
);

void main() {
  late FakeTaskRepository tasks;
  late FakeMediaRepository media;

  setUp(() {
    tasks = FakeTaskRepository();
    media = FakeMediaRepository();
  });

  test('створення: Creating → Success з новим id', () async {
    final bloc = CreateTaskBloc(tasks);
    addTearDown(bloc.close);
    final expectation = expectLater(
      bloc.stream,
      emitsInOrder([
        isA<TaskCreatingState>(),
        isA<TaskCreateSuccessState>().having(
          (s) => s.task.id,
          'id',
          isNotEmpty,
        ),
      ]),
    );
    bloc.add(CreateTaskSubmitted(householdId: 'h1', task: sampleTask()));
    await expectation;
    expect(tasks.tasksOf('h1'), hasLength(1));
  });

  test('створення: помилка репозиторію дає стан помилки', () async {
    tasks.failure = Exception('permission-denied');
    final bloc = CreateTaskBloc(tasks);
    addTearDown(bloc.close);
    final expectation = expectLater(
      bloc.stream,
      emitsInOrder([isA<TaskCreatingState>(), isA<TaskCreateErrorState>()]),
    );
    bloc.add(CreateTaskSubmitted(householdId: 'h1', task: sampleTask()));
    await expectation;
  });

  test('фото: файл у сховищі, посилання в завданні', () async {
    final task = await tasks.add('h1', sampleTask());
    final bloc = UpdateTaskBloc(tasks, media);
    addTearDown(bloc.close);
    final expectation = expectLater(
      bloc.stream,
      emitsInOrder([isA<TaskUpdatingState>(), isA<TaskUpdateSuccessState>()]),
    );
    bloc.add(
      TaskPhotoSubmitted(
        householdId: 'h1',
        task: task,
        photo: PickedPhoto(bytes: Uint8List(3), extension: 'jpg'),
      ),
    );
    await expectation;
    expect(media.lastFolder, 'tasks/h1/${task.id}');
    expect(tasks.tasksOf('h1').single.photoUrl, startsWith('https://'));
  });

  test('фото: відмова сховища показується користувачу', () async {
    media.failure = const MediaException('Сховище відхилило файл');
    final task = await tasks.add('h1', sampleTask());
    final bloc = UpdateTaskBloc(tasks, media);
    addTearDown(bloc.close);
    final expectation = expectLater(
      bloc.stream,
      emitsInOrder([
        isA<TaskUpdatingState>(),
        isA<TaskUpdateErrorState>().having(
          (s) => s.message,
          'message',
          'Сховище відхилило файл',
        ),
      ]),
    );
    bloc.add(
      TaskPhotoSubmitted(
        householdId: 'h1',
        task: task,
        photo: PickedPhoto(bytes: Uint8List(3), extension: 'jpg'),
      ),
    );
    await expectation;
    expect(tasks.tasksOf('h1').single.photoUrl, isNull);
  });
}
