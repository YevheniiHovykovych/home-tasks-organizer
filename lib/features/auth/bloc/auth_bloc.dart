import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../data/models/auth_user.dart';
import '../../../data/repositories/auth_failure.dart';
import '../../../data/repositories/auth_repository.dart';
import 'auth_event.dart';
import 'auth_state.dart';

/// Керує станом реєстрації, входу, виходу та пароля.
///
/// Отримує [AuthRepository] через конструктор (впровадження залежності),
/// тому не знає, що за ним стоїть Firebase.
class AuthBloc extends Bloc<AuthEvent, AuthState> {
  AuthBloc(this._repository) : super(const AuthState()) {
    on<AuthStarted>(_onStarted);
    on<AuthLoginRequested>(_onLogin);
    on<AuthRegisterRequested>(_onRegister);
    on<AuthPasswordResetRequested>(_onPasswordReset);
    on<AuthPasswordChangeRequested>(_onPasswordChange);
    on<AuthLogoutRequested>(_onLogout);
  }

  final AuthRepository _repository;

  /// Поки триває реєстрація, зміни з потоку сеансу пропускаються.
  bool _isRegistering = false;

  /// Підписка на потік сеансу: вона живе стільки, скільки сам BLoC.
  Future<void> _onStarted(AuthStarted event, Emitter<AuthState> emit) {
    return emit.forEach<AuthUser?>(
      _repository.authStateChanges(),
      onData: _stateFor,
      onError: (error, stackTrace) {
        addError(error, stackTrace);
        return const AuthState(status: AuthStatus.unauthenticated);
      },
    );
  }

  AuthState _stateFor(AuthUser? user) {
    // Firebase повідомляє про вхід ще до того, як збережено ім'я нового
    // користувача: остаточний стан опублікує _onRegister.
    if (_isRegistering) return state;

    if (user == null) {
      // Помилку, яку вже показує екран, не затираємо.
      if (state.status == AuthStatus.unauthenticated) return state;
      return const AuthState(status: AuthStatus.unauthenticated);
    }
    final isSameUser =
        state.status == AuthStatus.authenticated && state.user?.uid == user.uid;
    if (isSameUser) return state;
    return AuthState(
      status: AuthStatus.authenticated,
      user: user,
      isSubmitting: state.isSubmitting,
    );
  }

  Future<void> _onLogin(
    AuthLoginRequested event,
    Emitter<AuthState> emit,
  ) async {
    if (state.isSubmitting) return; // повторне натискання ігнорується
    emit(state.copyWith(isSubmitting: true));
    try {
      await _repository.signIn(email: event.email, password: event.password);
      emit(_signedIn());
    } on AuthFailure catch (failure) {
      emit(
        state.copyWith(isSubmitting: false, errorMessage: failure.message),
      );
    }
  }

  Future<void> _onRegister(
    AuthRegisterRequested event,
    Emitter<AuthState> emit,
  ) async {
    if (state.isSubmitting) return;
    emit(state.copyWith(isSubmitting: true));
    _isRegistering = true;
    try {
      await _repository.signUp(
        name: event.name,
        email: event.email,
        password: event.password,
      );
      emit(_signedIn(isNewUser: true));
    } on AuthFailure catch (failure) {
      // Якщо акаунт уже створено, а не вдалося лише зберегти ім'я,
      // користувач усе одно вважається увійшовшим.
      if (_repository.currentUser != null) {
        emit(_signedIn(isNewUser: true));
      } else {
        emit(
          state.copyWith(isSubmitting: false, errorMessage: failure.message),
        );
      }
    } finally {
      _isRegistering = false;
    }
  }

  Future<void> _onPasswordReset(
    AuthPasswordResetRequested event,
    Emitter<AuthState> emit,
  ) async {
    if (state.isSubmitting) return;
    emit(state.copyWith(isSubmitting: true));
    try {
      await _repository.sendPasswordResetEmail(email: event.email);
      emit(
        state.copyWith(
          isSubmitting: false,
          notice: AuthNotice.passwordResetSent,
        ),
      );
    } on AuthFailure catch (failure) {
      emit(
        state.copyWith(isSubmitting: false, errorMessage: failure.message),
      );
    }
  }

  Future<void> _onPasswordChange(
    AuthPasswordChangeRequested event,
    Emitter<AuthState> emit,
  ) async {
    if (state.isSubmitting) return;
    emit(state.copyWith(isSubmitting: true));
    try {
      await _repository.changePassword(
        currentPassword: event.currentPassword,
        newPassword: event.newPassword,
      );
      emit(
        state.copyWith(
          isSubmitting: false,
          notice: AuthNotice.passwordChanged,
        ),
      );
    } on AuthFailure catch (failure) {
      emit(
        state.copyWith(isSubmitting: false, errorMessage: failure.message),
      );
      // Сеанс застарів: виходимо, щоб користувач увійшов знову.
      if (failure.requiresRecentLogin) await _signOut(emit);
    }
  }

  Future<void> _onLogout(
    AuthLogoutRequested event,
    Emitter<AuthState> emit,
  ) async {
    if (state.isSubmitting) return;
    emit(state.copyWith(isSubmitting: true));
    await _signOut(emit);
  }

  Future<void> _signOut(Emitter<AuthState> emit) async {
    try {
      await _repository.signOut();
      emit(const AuthState(status: AuthStatus.unauthenticated));
    } on AuthFailure catch (failure) {
      emit(
        state.copyWith(isSubmitting: false, errorMessage: failure.message),
      );
    }
  }

  AuthState _signedIn({bool isNewUser = false}) {
    final user = _repository.currentUser;
    if (user == null) {
      return const AuthState(status: AuthStatus.unauthenticated);
    }
    return AuthState(
      status: AuthStatus.authenticated,
      user: user,
      isNewUser: isNewUser,
    );
  }
}
