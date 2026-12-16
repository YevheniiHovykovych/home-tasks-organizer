import 'package:flutter/foundation.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../data/services/crash_service.dart';

/// Спостерігач за всіма BLoC і Cubit застосунку: зміни станів виводить
/// у консоль налагодження (якщо [enableLogging]), а помилки надсилає
/// до Crashlytics.
class AppBlocObserver extends BlocObserver {
  AppBlocObserver({this.enableLogging = true});

  /// Логування станів задає конфігурація середовища: у prod вимкнене.
  final bool enableLogging;

  @override
  void onChange(BlocBase<dynamic> bloc, Change<dynamic> change) {
    super.onChange(bloc, change);
    if (enableLogging) {
      debugPrint('${bloc.runtimeType} -> ${change.nextState}');
    }
  }

  @override
  void onError(BlocBase<dynamic> bloc, Object error, StackTrace stackTrace) {
    CrashService.recordNonFatal(
      error,
      stackTrace,
      reason: '${bloc.runtimeType}',
    );
    super.onError(bloc, error, stackTrace);
  }
}
