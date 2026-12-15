import 'package:cloud_firestore/cloud_firestore.dart';

import '../firestore/firestore_utils.dart';
import '../models/auth_user.dart';
import '../models/user_profile.dart';
import 'auth_repository.dart';
import 'profile_repository.dart';

/// Профіль у документі `users/{uid}`; ім'я та фото дублюються у Firebase
/// Authentication.
class FirestoreProfileRepository implements ProfileRepository {
  FirestoreProfileRepository(this._auth, {FirebaseFirestore? firestore})
    : _db = firestore ?? FirebaseFirestore.instance;

  final AuthRepository _auth;
  final FirebaseFirestore _db;

  DocumentReference<Map<String, dynamic>> _user(String userId) =>
      _db.collection('users').doc(userId);

  @override
  Future<void> ensure(AuthUser user) async {
    final document = _user(user.uid);
    try {
      final snapshot = await document.get();
      if (snapshot.data()?['email'] != null) return;
      await settle(
        document.set({
          'email': user.email,
          'name': user.displayName,
          'phone': '',
          'photoUrl': user.photoUrl,
          'updatedAt': FieldValue.serverTimestamp(),
        }, SetOptions(merge: true)),
      );
    } on FirebaseException {
      // Без мережі й кешу документ буде створено під час наступного входу.
    }
  }

  @override
  Stream<UserProfile> watch(AuthUser user) {
    return _user(user.uid).snapshots().map((snapshot) {
      final data = snapshot.data() ?? <String, dynamic>{};
      return UserProfile(
        uid: user.uid,
        name: data['name'] as String? ?? user.displayName,
        email: user.email,
        phone: data['phone'] as String? ?? '',
        photoUrl: data['photoUrl'] as String? ?? user.photoUrl,
      );
    });
  }

  @override
  Future<UserProfile> save(UserProfile profile) async {
    final saved = profile.copyWith(
      name: profile.name.trim(),
      phone: profile.phone.trim(),
    );
    await _auth.updateProfile(name: saved.name, photoUrl: saved.photoUrl);
    await settle(
      _user(saved.uid).set({
        'name': saved.name,
        'email': saved.email,
        'phone': saved.phone,
        'photoUrl': saved.photoUrl,
        'updatedAt': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true)),
    );
    return saved;
  }
}
