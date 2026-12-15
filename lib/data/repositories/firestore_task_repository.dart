import 'package:cloud_firestore/cloud_firestore.dart';

import '../firestore/firestore_utils.dart';
import '../models/task.dart';
import 'task_repository.dart';

/// Реалізація [TaskRepository] на Cloud Firestore. Завдання лежать у
/// підколекції `households/{householdId}/tasks`.
class FirestoreTaskRepository implements TaskRepository {
  FirestoreTaskRepository({FirebaseFirestore? firestore})
    : _db = firestore ?? FirebaseFirestore.instance;

  final FirebaseFirestore _db;

  /// Типізоване посилання на колекцію: `withConverter` сам перетворює
  /// документи на [Task] і навпаки.
  CollectionReference<Task> _tasks(String householdId) {
    return _db
        .collection('households')
        .doc(householdId)
        .collection('tasks')
        .withConverter<Task>(
          fromFirestore: (snapshot, _) =>
              Task.fromMap(snapshot.id, dartData(snapshot.data() ?? {})),
          toFirestore: (task, _) => task.toMap(),
        );
  }

  @override
  Stream<List<Task>> watchTasks(String householdId) {
    return _tasks(householdId)
        .orderBy('dueDate')
        .snapshots()
        .map((snapshot) => [for (final doc in snapshot.docs) doc.data()]);
  }

  @override
  Future<Task> add(String householdId, Task task) async {
    // doc() без аргументу генерує унікальний ідентифікатор на пристрої.
    final document = _tasks(householdId).doc();
    final saved = task.copyWith(id: document.id);
    await settle(document.set(saved));
    return saved;
  }

  @override
  Future<void> addAll(String householdId, List<Task> tasks) {
    final collection = _tasks(householdId);
    final batch = _db.batch();
    for (final task in tasks) {
      final document = collection.doc();
      batch.set(document, task.copyWith(id: document.id));
    }
    return settle(batch.commit());
  }

  @override
  Future<void> update(String householdId, Task task) {
    // update() змінює лише перелічені поля, решта документа зберігається.
    return settle(
      _tasks(householdId).doc(task.id).update({
        'title': task.title,
        'description': task.description,
        'category': task.category,
        'assigneeId': task.assigneeId,
        'dueDate': task.dueDate,
        'priority': task.priority.name,
        'repeat': task.repeat.name,
        'updatedAt': FieldValue.serverTimestamp(),
      }),
    );
  }

  @override
  Future<void> updateStatus(String householdId, Task task) {
    return settle(
      _tasks(householdId).doc(task.id).update({
        'status': task.status.name,
        'statusChangedAt': task.statusChangedAt,
        'updatedAt': FieldValue.serverTimestamp(),
      }),
    );
  }

  @override
  Future<void> updatePhoto(String householdId, String taskId, String photoUrl) {
    return settle(
      _tasks(householdId).doc(taskId).update({
        'photoUrl': photoUrl,
        'updatedAt': FieldValue.serverTimestamp(),
      }),
    );
  }

  @override
  Future<void> delete(String householdId, String taskId) {
    return settle(_tasks(householdId).doc(taskId).delete());
  }
}
