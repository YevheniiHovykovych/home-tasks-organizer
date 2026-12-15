import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:home_tasks_organizer/data/firestore/firestore_utils.dart';
import 'package:home_tasks_organizer/data/models/app_settings.dart';
import 'package:home_tasks_organizer/data/models/household.dart';
import 'package:home_tasks_organizer/data/models/member.dart';
import 'package:home_tasks_organizer/data/models/task.dart';
import 'package:home_tasks_organizer/data/repositories/settings_repository.dart';

import 'support/fakes.dart';

void main() {
  test('налаштування зберігаються та відновлюються', () async {
    final storage = MemoryKeyValueStorage();
    final repository = PreferencesSettingsRepository(storage);
    expect(repository.load().taskSort, TaskSort.dueDate);

    await repository.save(
      const AppSettings(taskSort: TaskSort.priority, hideCompleted: true),
    );
    final restored = PreferencesSettingsRepository(storage).load();
    expect(restored.taskSort, TaskSort.priority);
    expect(restored.hideCompleted, isTrue);
  });

  test('завдання перетворюється на документ і назад', () {
    final task = Task(
      id: 't1',
      title: 'Помити посуд',
      description: 'Після вечері',
      category: 'Кухня',
      assigneeId: 'u2',
      authorId: 'u1',
      createdAt: DateTime(2026, 12, 1, 10),
      dueDate: DateTime(2026, 12, 2, 19),
      status: TaskStatus.inProgress,
      priority: TaskPriority.high,
      repeat: TaskRepeat.daily,
    );

    // Firestore повертає дати як Timestamp.
    final document = {
      ...task.toMap(),
      'createdAt': Timestamp.fromDate(task.createdAt),
      'dueDate': Timestamp.fromDate(task.dueDate),
    };
    final restored = Task.fromMap('t1', dartData(document));

    expect(restored.title, task.title);
    expect(restored.dueDate, task.dueDate);
    expect(restored.status, TaskStatus.inProgress);
    expect(restored.priority, TaskPriority.high);
    expect(restored.photoUrl, isNull);
  });

  test('учасники домогосподарства впорядковані за датою приєднання', () {
    final household = Household(
      id: 'h1',
      name: 'Мій дім',
      inviteCode: 'A7K9-QX2',
      createdAt: DateTime(2026, 12),
      members: [
        Member(id: 'u2', name: 'Олена', joinedAt: DateTime(2026, 12, 5)),
        Member(
          id: 'u1',
          name: 'Євгеній',
          isAdmin: true,
          joinedAt: DateTime(2026, 12),
        ),
      ],
    );

    final restored = Household.fromMap('h1', household.toMap());

    expect(restored.members.map((m) => m.id), ['u1', 'u2']);
    expect(restored.isAdmin('u1'), isTrue);
    expect(restored.memberName('u2'), 'Олена');
  });
}
