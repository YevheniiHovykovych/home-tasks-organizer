/// Помилка автентифікації, зрозуміла інтерфейсу.
///
/// Екрани не працюють із `FirebaseAuthException` напряму: репозиторій
/// перетворює коди Firebase на [AuthFailure] з готовим українським
/// текстом, який можна одразу показати користувачу.
class AuthFailure implements Exception {
  const AuthFailure({required this.code, required this.message});

  /// Код помилки Firebase (наприклад, `email-already-in-use`) або власний.
  final String code;

  /// Повідомлення для користувача.
  final String message;

  /// Firebase вимагає свіжого входу для чутливої дії (зміна пароля).
  bool get requiresRecentLogin => code == 'requires-recent-login';

  /// Повідомлення за кодом помилки Firebase Authentication.
  static String messageFor(String code) {
    switch (code) {
      case 'invalid-email':
        return 'Некоректна адреса електронної пошти';
      case 'email-already-in-use':
        return 'Акаунт із такою електронною поштою вже існує';
      case 'weak-password':
        return 'Пароль надто простий: використайте щонайменше 8 символів, '
            'літери й цифри';
      case 'user-disabled':
        return 'Цей обліковий запис заблоковано';
      case 'user-not-found':
      case 'wrong-password':
      case 'invalid-credential':
        return 'Невірна електронна пошта або пароль';
      case 'too-many-requests':
        return 'Забагато спроб. Зачекайте кілька хвилин і повторіть';
      case 'network-request-failed':
        return "Немає з'єднання з інтернетом. Перевірте мережу й повторіть";
      case 'operation-not-allowed':
        return 'Вхід за електронною поштою вимкнено в налаштуваннях Firebase';
      case 'requires-recent-login':
        return 'Ця дія потребує повторного входу. Увійдіть знову й повторіть '
            'спробу';
      case 'no-current-user':
        return 'Сеанс завершено. Увійдіть в акаунт знову';
      default:
        return 'Не вдалося виконати дію ($code). Спробуйте пізніше';
    }
  }

  @override
  String toString() => 'AuthFailure($code): $message';
}
