import 'package:firebase_crashlytics/firebase_crashlytics.dart';

/// Тонка обгортка над Firebase Crashlytics.
///
/// Усі виклики до Crashlytics зібрано в одному місці: решта коду не
/// залежить від пакета, а його можна підмінити під час тестування.
class CrashService {
  CrashService._();

  static FirebaseCrashlytics get _crashlytics => FirebaseCrashlytics.instance;

  /// Додає запис у «журнал навігації» звіту (breadcrumb). Сам по собі
  /// звіт не створює: запис побачимо лише у звіті про наступну помилку.
  static void log(String message) => _crashlytics.log(message);

  /// Записує нефатальну помилку: застосунок працює далі, а звіт
  /// надсилається до Crashlytics разом із трасуванням стека.
  static Future<void> recordNonFatal(
    Object error,
    StackTrace stackTrace, {
    String? reason,
  }) {
    return _crashlytics.recordError(
      error,
      stackTrace,
      reason: reason,
      fatal: false,
    );
  }

  /// Прив'язує звіти до користувача. Передаємо лише службовий `uid`,
  /// без пошти й імені, щоб не збирати зайвих персональних даних.
  static Future<void> setUser(String? uid) {
    return _crashlytics.setUserIdentifier(uid ?? '');
  }
}
