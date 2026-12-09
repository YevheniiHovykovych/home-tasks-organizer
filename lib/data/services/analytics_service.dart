import 'package:firebase_analytics/firebase_analytics.dart';
import 'package:flutter/foundation.dart';

/// Тонка обгортка над Firebase Analytics.
///
/// Помилки аналітики ніколи не переривають роботу застосунку:
/// кожен виклик виконується через [_safe].
class AnalyticsService {
  AnalyticsService({FirebaseAnalytics? analytics}) : _override = analytics;

  /// Єдиний екземпляр, який використовує застосунок. Створюється під час
  /// першого звернення, тобто вже після `Firebase.initializeApp()`.
  static final AnalyticsService instance = AnalyticsService();

  final FirebaseAnalytics? _override;

  /// Звернення до Firebase відкладене до першого виклику, тому в тестах
  /// без Firebase помилку перехоплює [_safe].
  FirebaseAnalytics get _analytics => _override ?? FirebaseAnalytics.instance;

  /// Спостерігач навігатора: автоматично надсилає подію `screen_view`
  /// для кожного іменованого маршруту (`RouteSettings.name`).
  late final FirebaseAnalyticsObserver observer = FirebaseAnalyticsObserver(
    analytics: _analytics,
  );

  /// Стандартна подія `sign_up` (реєстрація за електронною поштою).
  Future<void> logSignUp() {
    return _safe(() => _analytics.logSignUp(signUpMethod: 'email'));
  }

  /// Стандартна подія `login` (вхід за електронною поштою).
  Future<void> logLogin() {
    return _safe(() => _analytics.logLogin(loginMethod: 'email'));
  }

  /// Перегляд екрана, який не є окремим маршрутом (вкладки нижньої
  /// навігації): `screen_view` із вказаною назвою екрана.
  Future<void> logScreen(String screenName) {
    return _safe(() => _analytics.logScreenView(screenName: screenName));
  }

  /// Користувацька подія, наприклад `password_reset_requested`.
  Future<void> logEvent(String name, {Map<String, Object>? parameters}) {
    return _safe(() => _analytics.logEvent(name: name, parameters: parameters));
  }

  /// Ідентифікатор користувача для звітів Analytics (`null` — скинути).
  Future<void> setUserId(String? id) {
    return _safe(() => _analytics.setUserId(id: id));
  }

  Future<void> _safe(Future<void> Function() action) async {
    try {
      await action();
    } catch (error) {
      debugPrint('Analytics: $error');
    }
  }
}
