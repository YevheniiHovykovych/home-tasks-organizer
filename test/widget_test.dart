import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:home_tasks_organizer/core/utils/validators.dart';
import 'package:home_tasks_organizer/core/widgets/widgets.dart';
import 'package:home_tasks_organizer/data/repositories/settings_repository.dart';
import 'package:home_tasks_organizer/features/profile/settings_section.dart';
import 'package:home_tasks_organizer/features/settings/cubit/settings_cubit.dart';

import 'support/fakes.dart';

void main() {
  group('Validators', () {
    test('електронна пошта: порожня й некоректна відхиляються', () {
      expect(Validators.email(''), isNotNull);
      expect(Validators.email('abc'), isNotNull);
      expect(Validators.email('user@example'), isNotNull);
      expect(Validators.email('user@example.com'), isNull);
    });

    test('пароль: щонайменше 8 символів, літери та цифри', () {
      expect(Validators.password('abc123'), isNotNull);
      expect(Validators.password('abcdefgh'), isNotNull);
      expect(Validators.password('12345678'), isNotNull);
      expect(Validators.password('Pass1234'), isNull);
    });

    test('підтвердження пароля має збігатися', () {
      expect(Validators.confirmPassword('Pass1234', 'Pass1234'), isNull);
      expect(Validators.confirmPassword('Pass12345', 'Pass1234'), isNotNull);
    });

    test("ім'я: обов'язкове", () {
      expect(Validators.name('  '), isNotNull);
      expect(Validators.name('Євгеній'), isNull);
    });

    test("телефон необов'язковий, формат +380XXXXXXXXX", () {
      expect(Validators.phone(''), isNull);
      expect(Validators.phone('+380 67 123 45 67'), isNull);
      expect(Validators.phone('0671234567'), isNotNull);
    });

    test('посилання на фото: лише HTTPS', () {
      expect(Validators.httpsUrl('http://example.com/a.png'), isNotNull);
      expect(Validators.httpsUrl('https://'), isNotNull);
      expect(Validators.httpsUrl('https://example.com/a.png'), isNull);
    });

    test('код запрошення: формат A7K9-QX2', () {
      expect(Validators.inviteCode('a7k9-qx2'), isNull);
      expect(Validators.inviteCode('A7K9QX2'), isNotNull);
    });
  });

  testWidgets('Форма показує помилку під полем із некоректною поштою', (
    tester,
  ) async {
    final formKey = GlobalKey<FormState>();
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Form(
            key: formKey,
            child: const AppTextField(
              label: 'Електронна пошта',
              validator: Validators.email,
            ),
          ),
        ),
      ),
    );

    await tester.enterText(find.byType(TextFormField), 'abc');
    expect(formKey.currentState!.validate(), isFalse);
    await tester.pump();

    expect(
      find.text('Введіть коректну адресу електронної пошти'),
      findsOneWidget,
    );
  });

  testWidgets('Перемикач налаштувань оновлює стан і сховище', (tester) async {
    final storage = MemoryKeyValueStorage();
    await tester.pumpWidget(
      BlocProvider(
        create: (_) => SettingsCubit(PreferencesSettingsRepository(storage)),
        child: const MaterialApp(
          home: Scaffold(body: SettingsSection()),
        ),
      ),
    );

    await tester.tap(find.text('Приховувати виконані завдання'));
    await tester.pumpAndSettle();

    expect(
      storage.values[PreferencesSettingsRepository.hideCompletedKey],
      isTrue,
    );
  });
}
