import 'package:shared_preferences/shared_preferences.dart';

/// Сховище «ключ — значення» для невеликих простих даних.
///
/// Інтерфейс дає змогу в тестах замінити SharedPreferences на звичайну
/// `Map` у пам'яті.
abstract interface class KeyValueStorage {
  String? getString(String key);
  bool? getBool(String key);
  Future<void> setString(String key, String value);
  Future<void> setBool(String key, bool value);
  Future<void> remove(String key);
}

/// Реалізація на SharedPreferences. На Android значення лежать у файлі
/// `shared_prefs/FlutterSharedPreferences.xml` застосунку.
///
/// Читання синхронне, бо `SharedPreferences.getInstance()` один раз
/// завантажує всі значення в пам'ять; запис асинхронний.
class PreferencesStorage implements KeyValueStorage {
  const PreferencesStorage(this._preferences);

  final SharedPreferences _preferences;

  @override
  String? getString(String key) => _preferences.getString(key);

  @override
  bool? getBool(String key) => _preferences.getBool(key);

  @override
  Future<void> setString(String key, String value) async {
    await _preferences.setString(key, value);
  }

  @override
  Future<void> setBool(String key, bool value) async {
    await _preferences.setBool(key, value);
  }

  @override
  Future<void> remove(String key) async {
    await _preferences.remove(key);
  }
}
