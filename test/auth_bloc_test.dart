import 'package:flutter_test/flutter_test.dart';
import 'package:home_tasks_organizer/data/models/auth_user.dart';
import 'package:home_tasks_organizer/data/repositories/auth_failure.dart';
import 'package:home_tasks_organizer/features/auth/bloc/auth_bloc.dart';
import 'package:home_tasks_organizer/features/auth/bloc/auth_event.dart';
import 'package:home_tasks_organizer/features/auth/bloc/auth_state.dart';

import 'support/fakes.dart';

/// Перевірка очікуваного стану за кількома полями.
Matcher authState({
  required AuthStatus status,
  bool isSubmitting = false,
  bool isNewUser = false,
  String? errorMessage,
}) {
  return isA<AuthState>()
      .having((s) => s.status, 'status', status)
      .having((s) => s.isSubmitting, 'isSubmitting', isSubmitting)
      .having((s) => s.isNewUser, 'isNewUser', isNewUser)
      .having((s) => s.errorMessage, 'errorMessage', errorMessage);
}

void main() {
  late FakeAuthRepository repository;
  late AuthBloc bloc;

  setUp(() {
    repository = FakeAuthRepository();
    bloc = AuthBloc(repository);
  });

  tearDown(() => bloc.close());

  test('збережений сеанс відновлюється під час запуску', () async {
    final restored = AuthBloc(
      FakeAuthRepository(user: const AuthUser(uid: 'u1')),
    );
    final expectation = expectLater(
      restored.stream,
      emits(authState(status: AuthStatus.authenticated)),
    );
    restored.add(const AuthStarted());
    await expectation;
    await restored.close();
  });

  test('успішний вхід: завантаження, потім authenticated', () async {
    final expectation = expectLater(
      bloc.stream,
      emitsInOrder([
        authState(status: AuthStatus.unknown, isSubmitting: true),
        authState(status: AuthStatus.authenticated),
      ]),
    );
    bloc.add(
      const AuthLoginRequested(email: 'a@b.com', password: 'Pass1234'),
    );
    await expectation;
  });

  test('невдалий вхід публікує текст помилки', () async {
    repository.failure = const AuthFailure(
      code: 'invalid-credential',
      message: 'Невірна електронна пошта або пароль',
    );
    final expectation = expectLater(
      bloc.stream,
      emitsInOrder([
        authState(status: AuthStatus.unknown, isSubmitting: true),
        authState(
          status: AuthStatus.unknown,
          errorMessage: 'Невірна електронна пошта або пароль',
        ),
      ]),
    );
    bloc.add(const AuthLoginRequested(email: 'a@b.com', password: 'wrong'));
    await expectation;
  });

  test('після реєстрації користувач позначений як новий', () async {
    final expectation = expectLater(
      bloc.stream,
      emitsInOrder([
        authState(status: AuthStatus.unknown, isSubmitting: true),
        authState(status: AuthStatus.authenticated, isNewUser: true),
      ]),
    );
    bloc.add(
      const AuthRegisterRequested(
        name: 'Олена',
        email: 'a@b.com',
        password: 'Pass1234',
      ),
    );
    await expectation;
  });

  test('вихід переводить у стан unauthenticated', () async {
    final loggedIn = bloc.stream.firstWhere(
      (s) => s.status == AuthStatus.authenticated && !s.isSubmitting,
    );
    bloc.add(
      const AuthLoginRequested(email: 'a@b.com', password: 'Pass1234'),
    );
    await loggedIn;

    final loggedOut = bloc.stream.firstWhere(
      (s) => s.status == AuthStatus.unauthenticated,
    );
    bloc.add(const AuthLogoutRequested());
    await loggedOut;
    expect(repository.currentUser, isNull);
  });
}
