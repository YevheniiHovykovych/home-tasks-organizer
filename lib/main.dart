import 'dart:ui' show PlatformDispatcher;

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_crashlytics/firebase_crashlytics.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'app.dart';
import 'app_dependencies.dart';
import 'core/bloc/app_bloc_observer.dart';
import 'core/config/app_config.dart';
import 'data/repositories/firebase_auth_repository.dart';
import 'data/repositories/firestore_household_repository.dart';
import 'data/repositories/firestore_notification_repository.dart';
import 'data/repositories/firestore_profile_repository.dart';
import 'data/repositories/firestore_task_repository.dart';
import 'data/repositories/supabase_media_repository.dart';
import 'data/services/analytics_service.dart';
import 'data/storage/key_value_storage.dart';
import 'firebase_options.dart';

/// Точка входу застосунку «Органайзер домашніх справ».
///
/// Перед запуском інтерфейсу ініціалізуються Firebase та сховище налаштувань,
/// підключаються обробники помилок і створюються репозиторії.
Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);

  // Локальний кеш Firestore: дані доступні без мережі, а зміни надсилаються
  // на сервер після відновлення з'єднання.
  FirebaseFirestore.instance.settings = const Settings(
    persistenceEnabled: true,
  );

  // Помилки фреймворку Flutter (наприклад, виняток у обробнику натискання).
  FlutterError.onError = FirebaseCrashlytics.instance.recordFlutterFatalError;

  // Асинхронні помилки, які не перехопив жоден try/catch.
  PlatformDispatcher.instance.onError = (error, stack) {
    FirebaseCrashlytics.instance.recordError(error, stack, fatal: true);
    return true;
  };

  // Конфігурація середовища (dev/prod) приходить із --dart-define-from-file.
  const config = AppConfig.current;
  if (config.enableLogging) {
    debugPrint('Середовище: ${config.environment.code}');
  }

  // Зміни станів і помилки всіх BLoC.
  Bloc.observer = AppBlocObserver(enableLogging: config.enableLogging);

  final preferences = await SharedPreferences.getInstance();
  final auth = FirebaseAuthRepository();
  final dependencies = AppDependencies(
    auth: auth,
    keyValue: PreferencesStorage(preferences),
    profile: FirestoreProfileRepository(auth),
    tasks: FirestoreTaskRepository(),
    household: FirestoreHouseholdRepository(),
    notifications: FirestoreNotificationRepository(),
    media: SupabaseMediaRepository(),
  );

  runApp(
    HomeTasksApp(
      dependencies: dependencies,
      config: config,
      // Надсилає в Firebase Analytics screen_view для іменованих маршрутів.
      navigatorObservers: [AnalyticsService.instance.observer],
    ),
  );
}
