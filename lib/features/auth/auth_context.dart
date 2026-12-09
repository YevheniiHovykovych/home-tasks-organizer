import 'package:flutter/widgets.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import 'bloc/auth_bloc.dart';

/// Скорочення для частого звернення до поточного користувача.
extension CurrentUserContext on BuildContext {
  /// `uid` користувача (порожній рядок, якщо вхід не виконано).
  String get currentUserId => read<AuthBloc>().state.user?.uid ?? '';
}
