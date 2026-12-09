import 'json_storage.dart';

/// Куди передавати помилки читання сховища (у застосунку — Crashlytics).
typedef ErrorReporter =
    void Function(Object error, StackTrace stackTrace, String reason);

/// Список об'єктів одного користувача у [JsonStorage] з копією в пам'яті.
///
/// Узагальнений клас (аналог шаблону C++): ту саму логіку використовують
/// завдання та сповіщення.
class LocalListStore<T> {
  LocalListStore({
    required this.storage,
    required this.name,
    required this.fromJson,
    required this.toJson,
    this.reportError,
  });

  final JsonStorage storage;

  /// Суфікс імені документа: `tasks`, `notifications`.
  final String name;
  final T Function(Map<String, dynamic> json) fromJson;
  final Map<String, dynamic> Function(T item) toJson;
  final ErrorReporter? reportError;

  String? _owner;
  List<T> _items = [];

  List<T> get items => List<T>.unmodifiable(_items);

  /// Читає список користувача [owner]. Якщо документа ще немає (або він
  /// пошкоджений), записує й повертає початкові дані [seed].
  Future<List<T>> load(String owner, {required List<T> Function() seed}) async {
    _owner = owner;
    try {
      final json = await storage.read(_key);
      if (json is List) {
        _items = [
          for (final item in json) fromJson(item as Map<String, dynamic>),
        ];
        return items;
      }
    } catch (error, stackTrace) {
      reportError?.call(error, stackTrace, 'LocalListStore($name).load');
    }
    return save(seed());
  }

  /// Замінює весь список. Копія в пам'яті оновлюється одразу (до першого
  /// `await`), тому дві швидкі операції поспіль не затирають одна одну.
  Future<List<T>> save(List<T> newItems) async {
    final snapshot = List<T>.of(newItems);
    _items = snapshot;
    await storage.write(_key, [for (final item in snapshot) toJson(item)]);
    return List<T>.unmodifiable(snapshot);
  }

  String get _key {
    final owner = _owner;
    if (owner == null) throw StateError('Спочатку викличте load()');
    return '${owner}_$name';
  }
}
