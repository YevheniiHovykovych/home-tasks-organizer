import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

import '../../data/repositories/auth_repository.dart';
import '../shell/main_shell.dart';
import 'login_screen.dart';

/// Стартовий екран: вирішує, що показати за станом автентифікації.
///
/// Firebase зберігає сеанс на пристрої, тож після перезапуску застосунку
/// потік [AuthRepository.authStateChanges] повертає користувача, який уже
/// входив. Тоді одразу відкривається головний екран (відновлення сеансу),
/// інакше — екран входу.
class AuthGate extends StatelessWidget {
  const AuthGate({super.key});

  /// Відкриває шлюз як кореневий екран (наприклад, після виходу з акаунта).
  static void open(BuildContext context) {
    Navigator.of(context).pushAndRemoveUntil(
      MaterialPageRoute<void>(builder: (_) => const AuthGate()),
      (route) => false,
    );
  }

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<User?>(
      stream: AuthRepository.instance.authStateChanges(),
      builder: (context, snapshot) {
        // Поки Firebase читає збережений сеанс, показуємо індикатор.
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Scaffold(
            body: Center(child: CircularProgressIndicator()),
          );
        }
        if (snapshot.hasData) return const MainShell();
        return const LoginScreen();
      },
    );
  }
}
