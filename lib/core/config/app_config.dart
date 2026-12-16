/// Середовище виконання застосунку.
enum AppEnvironment {
  /// Розробка й тестування: докладне логування, позначка середовища.
  dev('dev', 'Розробка (dev)', 'Органайзер DEV'),

  /// Робоча версія для користувачів: без налагоджувальних виводів.
  prod('prod', 'Продакшн (prod)', 'Органайзер домашніх справ');

  const AppEnvironment(this.code, this.label, this.appName);

  /// Код середовища: значення параметра `APP_ENV`, ім'я flavor і файлу
  /// `config/<code>.json`.
  final String code;

  /// Назва для відображення в інтерфейсі.
  final String label;

  /// Назва застосунку в списку останніх програм Android.
  final String appName;

  /// Повертає середовище за кодом; невідомий код дає [dev].
  static AppEnvironment fromCode(String code) {
    for (final environment in values) {
      if (environment.code == code) return environment;
    }
    return dev;
  }
}

/// Конфігурація середовища, яка задається під час запуску або збірки через
/// `--dart-define` чи `--dart-define-from-file=config/<flavor>.json`.
///
/// Значення читає `String.fromEnvironment` / `bool.fromEnvironment` під час
/// компіляції, тому вони потрапляють у застосунок як константи й не потребують
/// ручних змін коду. Без `--dart-define` діють безпечні значення для dev.
class AppConfig {
  const AppConfig({
    required this.environment,
    required this.enableLogging,
    required this.showEnvironmentBadge,
  });

  static const String _environmentCode = String.fromEnvironment(
    'APP_ENV',
    defaultValue: 'dev',
  );
  static const bool _enableLogging = bool.fromEnvironment(
    'ENABLE_LOGGING',
    defaultValue: true,
  );
  static const bool _showEnvironmentBadge = bool.fromEnvironment(
    'SHOW_ENV_BADGE',
    defaultValue: true,
  );

  /// Конфігурація поточного запуску.
  static const AppConfig current = AppConfig(
    environment: _environmentCode == 'prod'
        ? AppEnvironment.prod
        : AppEnvironment.dev,
    enableLogging: _enableLogging,
    showEnvironmentBadge: _showEnvironmentBadge,
  );

  final AppEnvironment environment;

  /// Виводити зміни станів BLoC у консоль налагодження.
  final bool enableLogging;

  /// Показувати кольорову смугу й блок «Середовище» в інтерфейсі.
  final bool showEnvironmentBadge;

  bool get isProd => environment == AppEnvironment.prod;

  /// Назва застосунку для `MaterialApp.title`.
  String get appName => environment.appName;
}
