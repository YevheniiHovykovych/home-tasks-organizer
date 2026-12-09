import '../../../data/models/auth_user.dart';

/// Чи виконано вхід. `unknown` — сеанс ще відновлюється.
enum AuthStatus { unknown, unauthenticated, authenticated }

/// Одноразові повідомлення про успішну дію.
enum AuthNotice { passwordResetSent, passwordChanged }

/// Незмінний стан автентифікації.
final class AuthState {
  const AuthState({
    this.status = AuthStatus.unknown,
    this.user,
    this.isSubmitting = false,
    this.isNewUser = false,
    this.errorMessage,
    this.notice,
  });

  final AuthStatus status;
  final AuthUser? user;

  /// Триває запит: кнопки заблоковано, показується індикатор.
  final bool isSubmitting;

  /// Користувач щойно зареєструвався й ще не має домогосподарства.
  final bool isNewUser;

  final String? errorMessage;
  final AuthNotice? notice;

  /// Копія зі зміненими полями. [errorMessage] і [notice] одноразові:
  /// якщо їх не передано, вони очищаються.
  AuthState copyWith({
    bool? isSubmitting,
    String? errorMessage,
    AuthNotice? notice,
  }) {
    return AuthState(
      status: status,
      user: user,
      isNewUser: isNewUser,
      isSubmitting: isSubmitting ?? this.isSubmitting,
      errorMessage: errorMessage,
      notice: notice,
    );
  }

  @override
  String toString() {
    return 'AuthState(status: ${status.name}, submitting: $isSubmitting, '
        'error: $errorMessage)';
  }
}
