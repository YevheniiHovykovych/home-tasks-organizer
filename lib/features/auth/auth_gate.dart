import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../core/utils/ui_utils.dart';
import '../shell/main_shell.dart';
import 'bloc/auth_bloc.dart';
import 'bloc/auth_state.dart';
import 'login_screen.dart';

/// Стартовий екран: показує вхід або головну частину застосунку залежно
/// від стану [AuthBloc]. Тут же в одному місці виводяться повідомлення
/// автентифікації, тому екрани входу їх не дублюють.
class AuthGate extends StatelessWidget {
  const AuthGate({super.key});

  void _showMessage(BuildContext context, AuthState state) {
    final error = state.errorMessage;
    if (error != null) {
      showAppError(context, error);
      return;
    }
    switch (state.notice) {
      case AuthNotice.passwordResetSent:
        // Firebase не розкриває, чи існує акаунт із такою поштою.
        showAppMessage(
          context,
          'Якщо акаунт із такою поштою існує, на неї надіслано лист '
          'із посиланням для відновлення пароля',
        );
      case AuthNotice.passwordChanged:
        showAppMessage(context, 'Пароль успішно змінено');
      case null:
        break;
    }
  }

  @override
  Widget build(BuildContext context) {
    return MultiBlocListener(
      listeners: [
        // Увійшли або вийшли — закриваємо всі екрани поверх шлюзу.
        BlocListener<AuthBloc, AuthState>(
          listenWhen: (previous, current) => previous.status != current.status,
          listener: (context, state) {
            Navigator.of(context).popUntil((route) => route.isFirst);
          },
        ),
        BlocListener<AuthBloc, AuthState>(
          listenWhen: (previous, current) =>
              current.errorMessage != null || current.notice != null,
          listener: _showMessage,
        ),
      ],
      child: BlocBuilder<AuthBloc, AuthState>(
        buildWhen: (previous, current) => previous.status != current.status,
        builder: (context, state) => switch (state.status) {
          AuthStatus.unknown => const Scaffold(
            body: Center(child: CircularProgressIndicator()),
          ),
          AuthStatus.unauthenticated => const LoginScreen(),
          // Новому користувачу відкриваємо вкладку «Дім»: спершу треба
          // створити домогосподарство або приєднатися до нього.
          AuthStatus.authenticated => MainShell(
            initialIndex: state.isNewUser ? 2 : 0,
          ),
        },
      ),
    );
  }
}
