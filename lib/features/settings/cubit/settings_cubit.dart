import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../data/models/app_settings.dart';
import '../../../data/repositories/settings_repository.dart';

/// Налаштування застосунку. Стан — сам об'єкт [AppSettings].
///
/// Початкове значення читається з пристрою одразу в конструкторі, а кожна
/// зміна публікується та зберігається.
class SettingsCubit extends Cubit<AppSettings> {
  SettingsCubit(SettingsRepository repository)
    : _repository = repository,
      super(repository.load());

  final SettingsRepository _repository;

  Future<void> setTaskSort(TaskSort sort) {
    return _update(state.copyWith(taskSort: sort));
  }

  Future<void> setHideCompleted(bool value) {
    return _update(state.copyWith(hideCompleted: value));
  }

  Future<void> setRemindersEnabled(bool value) {
    return _update(state.copyWith(remindersEnabled: value));
  }

  Future<void> _update(AppSettings settings) async {
    emit(settings);
    try {
      await _repository.save(settings);
    } catch (error, stackTrace) {
      addError(error, stackTrace);
    }
  }
}
