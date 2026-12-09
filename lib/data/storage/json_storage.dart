import 'dart:convert';
import 'dart:io';

/// Сховище JSON-документів: списки об'єктів, які завеликі для пар
/// «ключ — значення».
abstract interface class JsonStorage {
  /// Повертає розібраний JSON або `null`, якщо документа немає.
  Future<Object?> read(String key);
  Future<void> write(String key, Object value);
  Future<void> delete(String key);
}

/// Кожен документ — окремий файл `<key>.json` у приватному каталозі
/// застосунку (на Android — `app_flutter`).
class FileJsonStorage implements JsonStorage {
  FileJsonStorage(this._directory);

  /// Звідки брати каталог. У застосунку це
  /// `getApplicationDocumentsDirectory`, у тестах — тимчасовий каталог.
  final Future<Directory> Function() _directory;

  /// Черга записів: наступний починається лише після попереднього.
  Future<void> _queue = Future<void>.value();

  @override
  Future<Object?> read(String key) async {
    await _queue;
    final file = await _file(key);
    if (!await file.exists()) return null;
    final Object? json = jsonDecode(await file.readAsString());
    return json;
  }

  @override
  Future<void> write(String key, Object value) {
    final text = jsonEncode(value);
    return _enqueue(() async {
      final file = await _file(key);
      // Спочатку тимчасовий файл, потім перейменування: якщо процес
      // зупинять посеред запису, старий документ залишиться цілим.
      final temporary = File('${file.path}.tmp');
      await temporary.writeAsString(text, flush: true);
      await temporary.rename(file.path);
    });
  }

  @override
  Future<void> delete(String key) {
    return _enqueue(() async {
      final file = await _file(key);
      if (await file.exists()) await file.delete();
    });
  }

  Future<File> _file(String key) async {
    final directory = await _directory();
    return File('${directory.path}${Platform.pathSeparator}$key.json');
  }

  Future<void> _enqueue(Future<void> Function() action) {
    final result = _queue.then((_) => action());
    // Помилка однієї операції не повинна блокувати наступні.
    _queue = result.catchError((Object _) {});
    return result;
  }
}
