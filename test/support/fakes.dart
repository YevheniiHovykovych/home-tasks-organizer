import 'dart:async';
import 'dart:convert';

import 'package:home_tasks_organizer/data/models/auth_user.dart';
import 'package:home_tasks_organizer/data/repositories/auth_failure.dart';
import 'package:home_tasks_organizer/data/repositories/auth_repository.dart';
import 'package:home_tasks_organizer/data/storage/json_storage.dart';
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

/// Сховище JSON-документів у пам'яті (з тим самим кодуванням, що й у файлі).
class MemoryJsonStorage implements JsonStorage {
  final Map<String, String> documents = {};

  @override
  Future<Object?> read(String key) async {
    final text = documents[key];
    if (text == null) return null;
    final Object? json = jsonDecode(text);
    return json;
  }

  @override
  Future<void> write(String key, Object value) async {
    documents[key] = jsonEncode(value);
  }

  @override
  Future<void> delete(String key) async {
    documents.remove(key);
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
