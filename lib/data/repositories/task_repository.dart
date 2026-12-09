import '../demo_data.dart';
import '../models/task.dart';
import '../storage/json_storage.dart';
import '../storage/local_list_store.dart';

/// CRUD-операції над побутовими завданнями. Кожна операція повертає
/// актуальний список, щоб BLoC одразу опублікував новий стан.
abstract interface class TaskRepository {
  /// Читає завдання користувача; під час першого входу з [seedDemo]
  /// записує демонстраційні дані.
  Future<List<Task>> load(String userId, {required bool seedDemo});
  Future<List<Task>> add(Task task);
  Future<List<Task>> update(Task task);
  Future<List<Task>> delete(String taskId);

  /// Замінює всі завдання (після створення чи зміни домогосподарства).
  Future<List<Task>> reset({required bool seedDemo});
}

/// Зберігає завдання на пристрої у файлі `<uid>_tasks.json`. У наступних
/// лабораторних цю реалізацію можна замінити на хмарну.
class LocalTaskRepository implements TaskRepository {
  LocalTaskRepository(JsonStorage storage, {ErrorReporter? reportError})
    : _store = LocalListStore<Task>(
        storage: storage,
        name: 'tasks',
        fromJson: Task.fromJson,
        toJson: (task) => task.toJson(),
        reportError: reportError,
      );

  final LocalListStore<Task> _store;
  String _userId = '';

  @override
  Future<List<Task>> load(String userId, {required bool seedDemo}) {
    _userId = userId;
    return _store.load(userId, seed: () => _initial(seedDemo));
  }

  @override
  Future<List<Task>> add(Task task) {
    return _store.save([..._store.items, task]);
  }

  @override
  Future<List<Task>> update(Task task) {
    return _store.save([
      for (final item in _store.items) item.id == task.id ? task : item,
    ]);
  }

  @override
  Future<List<Task>> delete(String taskId) {
    return _store.save([
      for (final item in _store.items)
        if (item.id != taskId) item,
    ]);
  }

  @override
  Future<List<Task>> reset({required bool seedDemo}) {
    return _store.save(_initial(seedDemo));
  }

  List<Task> _initial(bool seedDemo) {
    return seedDemo ? DemoData.tasks(_userId) : <Task>[];
  }
}
