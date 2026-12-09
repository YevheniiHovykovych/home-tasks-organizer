import 'dart:ui' show PlatformDispatcher;

import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_crashlytics/firebase_crashlytics.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:path_provider/path_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'app.dart';
import 'app_dependencies.dart';
import 'core/bloc/app_bloc_observer.dart';
import 'data/repositories/firebase_auth_repository.dart';
import 'data/services/analytics_service.dart';
import 'data/services/crash_service.dart';
import 'data/storage/json_storage.dart';
import 'data/storage/key_value_storage.dart';
import 'firebase_options.dart';

/// Точка входу застосунку «Органайзер домашніх справ».
///
/// Перед запуском інтерфейсу ініціалізуються Firebase та локальні сховища,
/// підключаються обробники помилок і створюються репозиторії.
Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);

  // Помилки фреймворку Flutter (наприклад, виняток у обробнику натискання).
  FlutterError.onError = FirebaseCrashlytics.instance.recordFlutterFatalError;

  // Асинхронні помилки, які не перехопив жоден try/catch.
  PlatformDispatcher.instance.onError = (error, stack) {
    FirebaseCrashlytics.instance.recordError(error, stack, fatal: true);
    return true;
  };

  // Зміни станів і помилки всіх BLoC.
  Bloc.observer = AppBlocObserver();

  final preferences = await SharedPreferences.getInstance();
  final dependencies = AppDependencies(
    auth: FirebaseAuthRepository(),
    keyValue: PreferencesStorage(preferences),
    json: FileJsonStorage(getApplicationDocumentsDirectory),
    reportError: (error, stackTrace, reason) {
      CrashService.recordNonFatal(error, stackTrace, reason: reason);
    },
  );

  runApp(
    HomeTasksApp(
      dependencies: dependencies,
      // Надсилає в Firebase Analytics screen_view для іменованих маршрутів.
      navigatorObservers: [AnalyticsService.instance.observer],
    ),
  );
}
