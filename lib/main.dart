import 'dart:ui' show PlatformDispatcher;

import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_crashlytics/firebase_crashlytics.dart';
import 'package:flutter/material.dart';

import 'app.dart';
import 'firebase_options.dart';

/// Точка входу застосунку «Органайзер домашніх справ».
///
/// Перед запуском інтерфейсу ініціалізується Firebase і підключаються
/// обробники необроблених помилок, які передають їх до Crashlytics.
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

  runApp(const HomeTasksApp());
}
