import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_localizations/flutter_localizations.dart';

import 'app_dependencies.dart';
import 'core/config/app_config.dart';
import 'core/theme/app_theme.dart';
import 'core/widgets/environment_banner.dart';
import 'data/repositories/auth_repository.dart';
import 'data/repositories/household_repository.dart';
import 'data/repositories/media_repository.dart';
import 'data/repositories/notification_repository.dart';
import 'data/repositories/profile_repository.dart';
import 'data/repositories/settings_repository.dart';
import 'data/repositories/task_repository.dart';
import 'features/auth/auth_gate.dart';
import 'features/auth/bloc/auth_bloc.dart';
import 'features/auth/bloc/auth_event.dart';
import 'features/household/cubit/household_cubit.dart';
import 'features/notifications/cubit/notifications_cubit.dart';
import 'features/profile/cubit/profile_cubit.dart';
import 'features/session/session_listener.dart';
import 'features/settings/cubit/settings_cubit.dart';
import 'features/tasks/bloc/tasks_bloc.dart';

/// Кореневий віджет застосунку: репозиторії, BLoC-и, тема, локалізація
/// та стартовий екран.
///
/// Провайдери стоять вище за [MaterialApp], тому BLoC-и доступні на всіх
/// екранах, зокрема на відкритих через `Navigator`.
class HomeTasksApp extends StatelessWidget {
  const HomeTasksApp({
    super.key,
    required this.dependencies,
    this.navigatorObservers = const [],
    this.config = AppConfig.current,
  });

  final AppDependencies dependencies;
  final List<NavigatorObserver> navigatorObservers;

  /// Конфігурація середовища (dev/prod).
  final AppConfig config;

  @override
  Widget build(BuildContext context) {
    return MultiRepositoryProvider(
      providers: [
        RepositoryProvider<AuthRepository>.value(value: dependencies.auth),
        RepositoryProvider<ProfileRepository>.value(
          value: dependencies.profile,
        ),
        RepositoryProvider<SettingsRepository>.value(
          value: dependencies.settings,
        ),
        RepositoryProvider<TaskRepository>.value(value: dependencies.tasks),
        RepositoryProvider<HouseholdRepository>.value(
          value: dependencies.household,
        ),
        RepositoryProvider<NotificationRepository>.value(
          value: dependencies.notifications,
        ),
        RepositoryProvider<MediaRepository>.value(value: dependencies.media),
      ],
      child: MultiBlocProvider(
        providers: [
          BlocProvider<AuthBloc>(
            create: (context) =>
                AuthBloc(context.read<AuthRepository>())
                  ..add(const AuthStarted()),
          ),
          BlocProvider<ProfileCubit>(
            create: (context) => ProfileCubit(
              context.read<ProfileRepository>(),
              context.read<MediaRepository>(),
            ),
          ),
          BlocProvider<SettingsCubit>(
            create: (context) =>
                SettingsCubit(context.read<SettingsRepository>()),
          ),
          BlocProvider<TasksBloc>(
            create: (context) => TasksBloc(context.read<TaskRepository>()),
          ),
          BlocProvider<HouseholdCubit>(
            create: (context) =>
                HouseholdCubit(context.read<HouseholdRepository>()),
          ),
          BlocProvider<NotificationsCubit>(
            create: (context) =>
                NotificationsCubit(context.read<NotificationRepository>()),
          ),
        ],
        child: MaterialApp(
          title: config.appName,
          debugShowCheckedModeBanner: false,
          theme: AppTheme.light,
          // Кольорова смуга вгорі екрана позначає dev-середовище.
          builder: (context, child) => EnvironmentBanner(
            config: config,
            child: child ?? const SizedBox.shrink(),
          ),
          // Українська локалізація стандартних діалогів (дата, час).
          locale: const Locale('uk'),
          supportedLocales: const [Locale('uk')],
          localizationsDelegates: const [
            GlobalMaterialLocalizations.delegate,
            GlobalWidgetsLocalizations.delegate,
            GlobalCupertinoLocalizations.delegate,
          ],
          navigatorObservers: navigatorObservers,
          home: const SessionListener(child: AuthGate()),
        ),
      ),
    );
  }
}
