import 'dart:async';

import 'package:home_tasks_organizer/data/models/auth_user.dart';
import 'package:home_tasks_organizer/data/models/picked_photo.dart';
import 'package:home_tasks_organizer/data/models/task.dart';
import 'package:home_tasks_organizer/data/repositories/auth_failure.dart';
import 'package:home_tasks_organizer/data/repositories/auth_repository.dart';
import 'package:home_tasks_organizer/data/repositories/media_repository.dart';
import 'package:home_tasks_organizer/data/repositories/task_repository.dart';
import 'package:home_tasks_organizer/data/storage/key_value_storage.dart';

/// Підроблена автентифікація: працює без Firebase та мережі.
class FakeAuthRepository implements AuthRepository {
  FakeAuthRepository({this._user});

  final _changes = StreamController<AuthUser?>.broadcast();
  AuthUser? _user;

  /// Якщо задано, наступні дії завершаться цією помилкою.
  AuthFailure? failure;

  @override
  AuthUser? get currentUser => _user;

  @override
  Stream<AuthUser?> authStateChanges() {
    return Stream<AuthUser?>.multi((listener) {
      listener.add(_user);
      final subscription = _changes.stream.listen(listener.add);
      listener.onCancel = subscription.cancel;
    });
  }

  @override
  Future<void> signUp({
    required String name,
    required String email,
    required String password,
  }) async {
    _fail();
    _emit(AuthUser(uid: 'u1', email: email, displayName: name));
  }

  @override
  Future<void> signIn({
    required String email,
    required String password,
  }) async {
    _fail();
    _emit(AuthUser(uid: 'u1', email: email, displayName: 'Євгеній'));
  }

  @override
  Future<void> sendPasswordResetEmail({required String email}) async {
    _fail();
  }

  @override
  Future<void> signOut() async {
    _fail();
    _emit(null);
  }

  @override
  Future<void> updateProfile({required String name, String? photoUrl}) async {
    _fail();
    final user = _user;
    if (user == null) return;
    _user = AuthUser(
      uid: user.uid,
      email: user.email,
      displayName: name,
      photoUrl: photoUrl,
    );
  }

  @override
  Future<void> changePassword({
    required String currentPassword,
    required String newPassword,
  }) async {
    _fail();
  }

  void _emit(AuthUser? user) {
    _user = user;
    _changes.add(user);
  }

  void _fail() {
    final error = failure;
    if (error != null) throw error;
  }
}

/// Репозиторій завдань у пам'яті: поводиться як Firestore — після кожної
/// зміни слухачі потоку отримують новий список.
class FakeTaskRepository implements TaskRepository {
  final Map<String, List<Task>> _data = {};
  final _changes = StreamController<String>.broadcast();
  int _lastId = 0;

  /// Якщо задано, операції запису завершуються цією помилкою.
  Exception? failure;

  List<Task> tasksOf(String householdId) {
    return List<Task>.unmodifiable(_data[householdId] ?? const <Task>[]);
  }

  @override
  Stream<List<Task>> watchTasks(String householdId) {
    return Stream<List<Task>>.multi((listener) {
      listener.add(tasksOf(householdId));
      final subscription = _changes.stream
          .where((id) => id == householdId)
          .listen((_) => listener.add(tasksOf(householdId)));
      listener.onCancel = subscription.cancel;
    });
  }

  @override
  Future<Task> add(String householdId, Task task) async {
    _fail();
    final saved = task.copyWith(id: 't${++_lastId}');
    _set(householdId, [...tasksOf(householdId), saved]);
    return saved;
  }

  @override
  Future<void> addAll(String householdId, List<Task> tasks) async {
    for (final task in tasks) {
      await add(householdId, task);
    }
  }

  @override
  Future<void> update(String householdId, Task task) async {
    _fail();
    _replace(householdId, task.id, (_) => task);
  }

  @override
  Future<void> updateStatus(String householdId, Task task) async {
    _fail();
    _replace(householdId, task.id, (_) => task);
  }

  @override
  Future<void> updatePhoto(
    String householdId,
    String taskId,
    String photoUrl,
  ) async {
    _fail();
    _replace(householdId, taskId, (task) => task.copyWith(photoUrl: photoUrl));
  }

  @override
  Future<void> delete(String householdId, String taskId) async {
    _fail();
    _set(householdId, [
      for (final task in tasksOf(householdId))
        if (task.id != taskId) task,
    ]);
  }

  void _replace(String householdId, String taskId, Task Function(Task) change) {
    _set(householdId, [
      for (final task in tasksOf(householdId))
        task.id == taskId ? change(task) : task,
    ]);
  }

  void _set(String householdId, List<Task> tasks) {
    _data[householdId] = tasks;
    _changes.add(householdId);
  }

  void _fail() {
    final error = failure;
    if (error != null) throw error;
  }
}

/// Хмарне сховище без мережі: запам'ятовує теку й повертає посилання.
class FakeMediaRepository implements MediaRepository {
  String? lastFolder;
  MediaException? failure;

  @override
  Future<String> upload({
    required String folder,
    required PickedPhoto photo,
  }) async {
    final error = failure;
    if (error != null) throw error;
    lastFolder = folder;
    return 'https://example.com/$folder/photo.${photo.extension}';
  }
}

/// Заміна SharedPreferences звичайною `Map`.
class MemoryKeyValueStorage implements KeyValueStorage {
  final Map<String, Object> values = {};

  @override
  String? getString(String key) => values[key] as String?;

  @override
  bool? getBool(String key) => values[key] as bool?;

  @override
  Future<void> setString(String key, String value) async {
    values[key] = value;
  }

  @override
  Future<void> setBool(String key, bool value) async {
    values[key] = value;
  }

  @override
  Future<void> remove(String key) async {
    values.remove(key);
  }
}
