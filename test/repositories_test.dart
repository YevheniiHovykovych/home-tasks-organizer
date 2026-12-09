import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:home_tasks_organizer/data/demo_data.dart';
import 'package:home_tasks_organizer/data/models/app_settings.dart';
import 'package:home_tasks_organizer/data/models/member.dart';
import 'package:home_tasks_organizer/data/repositories/household_repository.dart';
import 'package:home_tasks_organizer/data/repositories/settings_repository.dart';
import 'package:home_tasks_organizer/data/storage/json_storage.dart';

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

  test('домогосподарство: створення, приєднання, вихід', () async {
    const user = Member(id: 'u1', name: 'Євгеній');
    final repository = LocalHouseholdRepository(MemoryJsonStorage());
    expect(await repository.load('u1', seed: () => null), isNull);

    final created = await repository.create(name: 'Мій дім', owner: user);
    expect(created.isAdmin('u1'), isTrue);
    expect(created.inviteCode.length, 8);

    await expectLater(
      repository.join(code: 'ZZZZ-999', member: user),
      throwsA(isA<HouseholdException>()),
    );
    final joined = await repository.join(
      code: DemoData.inviteCode.toLowerCase(),
      member: user,
    );
    expect(joined.isAdmin('u1'), isFalse);

    await repository.leave();
    expect(await repository.load('u1', seed: () => joined), isNull);
  });

  test('файлове сховище записує та читає JSON', () async {
    final directory = await Directory.systemTemp.createTemp('lr5_');
    addTearDown(() => directory.delete(recursive: true));
    final storage = FileJsonStorage(() async => directory);

    expect(await storage.read('list'), isNull);
    await storage.write('list', [
      {'id': '1'},
    ]);
    expect(await storage.read('list'), [
      {'id': '1'},
    ]);

    await storage.delete('list');
    expect(await storage.read('list'), isNull);
  });
}
