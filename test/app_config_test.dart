import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:home_tasks_organizer/core/config/app_config.dart';
import 'package:home_tasks_organizer/core/widgets/widgets.dart';

const _dev = AppConfig(
  environment: AppEnvironment.dev,
  enableLogging: true,
  showEnvironmentBadge: true,
);

const _prod = AppConfig(
  environment: AppEnvironment.prod,
  enableLogging: false,
  showEnvironmentBadge: false,
);

void main() {
  group('AppEnvironment', () {
    test('код середовища перетворюється на значення переліку', () {
      expect(AppEnvironment.fromCode('dev'), AppEnvironment.dev);
      expect(AppEnvironment.fromCode('prod'), AppEnvironment.prod);
    });

    test('невідомий код дає безпечне середовище dev', () {
      expect(AppEnvironment.fromCode(''), AppEnvironment.dev);
      expect(AppEnvironment.fromCode('staging'), AppEnvironment.dev);
    });
  });

  group('AppConfig', () {
    test('dev і prod мають різні назви застосунку', () {
      expect(_dev.appName, 'Органайзер DEV');
      expect(_prod.appName, 'Органайзер домашніх справ');
      expect(_dev.isProd, isFalse);
      expect(_prod.isProd, isTrue);
    });

    test('поточна конфігурація відповідає значенню APP_ENV', () {
      const code = String.fromEnvironment('APP_ENV', defaultValue: 'dev');
      expect(AppConfig.current.environment, AppEnvironment.fromCode(code));
    });
  });

  group('Інтерфейс середовища', () {
    testWidgets('dev: смуга-позначка показується', (tester) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: EnvironmentBanner(config: _dev, child: Scaffold()),
        ),
      );

      expect(find.byKey(EnvironmentBanner.stripKey), findsOneWidget);
    });

    testWidgets('prod: смуга-позначка прихована', (tester) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: EnvironmentBanner(config: _prod, child: Scaffold()),
        ),
      );

      expect(find.byKey(EnvironmentBanner.stripKey), findsNothing);
    });

    testWidgets('блок «Середовище» показує назву конфігурації', (tester) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(body: EnvironmentInfo(config: _prod)),
        ),
      );

      expect(find.text('Конфігурація: Продакшн (prod)'), findsOneWidget);
      expect(find.text('Логування станів BLoC: вимкнено'), findsOneWidget);
    });
  });
}
