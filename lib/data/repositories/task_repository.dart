import '../models/task.dart';

/// CRUD-операції над побутовими завданнями домогосподарства.
///
/// Список приходить потоком: після будь-якої зміни в базі (зокрема
/// зробленої іншим учасником) у нього надходить новий повний список.
abstract interface class TaskRepository {
  Stream<List<Task>> watchTasks(String householdId);

  /// Створює завдання й повертає його з присвоєним ідентифікатором.
  Future<Task> add(String householdId, Task task);

  /// Створює кілька завдань однією пакетною операцією.
  Future<void> addAll(String householdId, List<Task> tasks);

  /// Зберігає поля, які змінюються на формі редагування.
  Future<void> update(String householdId, Task task);

  /// Зберігає статус і час його зміни.
  Future<void> updateStatus(String householdId, Task task);

  /// Зберігає посилання на фото-підтвердження виконання.
  Future<void> updatePhoto(String householdId, String taskId, String photoUrl);

  Future<void> delete(String householdId, String taskId);
}
