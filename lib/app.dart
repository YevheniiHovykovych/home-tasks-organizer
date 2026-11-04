import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';

import 'core/theme/app_theme.dart';
import 'data/services/analytics_service.dart';
import 'features/auth/auth_gate.dart';

/// Кореневий віджет застосунку: тема, локалізація, аналітика навігації
/// та стартовий екран-шлюз за станом автентифікації.
class HomeTasksApp extends StatelessWidget {
  const HomeTasksApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Органайзер домашніх справ',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light,
      // Українська локалізація стандартних діалогів (вибір дати, часу).
      locale: const Locale('uk'),
      supportedLocales: const [Locale('uk')],
      localizationsDelegates: const [
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      // Надсилає в Firebase Analytics подію screen_view для іменованих маршрутів.
      navigatorObservers: [AnalyticsService.instance.observer],
      home: const AuthGate(),
    );
  }
}
