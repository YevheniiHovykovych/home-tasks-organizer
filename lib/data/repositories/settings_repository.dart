import '../models/app_settings.dart';
import '../storage/key_value_storage.dart';

/// Читання та збереження налаштувань застосунку.
abstract interface class SettingsRepository {
  AppSettings load();
  Future<void> save(AppSettings settings);
}

/// Кожне налаштування — окрема пара «ключ — значення» (SharedPreferences).
class PreferencesSettingsRepository implements SettingsRepository {
  const PreferencesSettingsRepository(this._storage);

  static const String sortKey = 'settings_task_sort';
  static const String hideCompletedKey = 'settings_hide_completed';
  static const String remindersKey = 'settings_reminders_enabled';

  final KeyValueStorage _storage;

  @override
  AppSettings load() {
    const defaults = AppSettings();
    return AppSettings(
      taskSort:
          TaskSort.values.asNameMap()[_storage.getString(sortKey)] ??
          defaults.taskSort,
      hideCompleted:
          _storage.getBool(hideCompletedKey) ?? defaults.hideCompleted,
      remindersEnabled:
          _storage.getBool(remindersKey) ?? defaults.remindersEnabled,
    );
  }

  @override
  Future<void> save(AppSettings settings) async {
    await _storage.setString(sortKey, settings.taskSort.name);
    await _storage.setBool(hideCompletedKey, settings.hideCompleted);
    await _storage.setBool(remindersKey, settings.remindersEnabled);
  }
}
