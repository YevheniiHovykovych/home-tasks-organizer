import '../models/auth_user.dart';
import '../models/user_profile.dart';
import '../storage/key_value_storage.dart';
import 'auth_repository.dart';

/// Дані профілю з двох джерел: Firebase Authentication та пристрій.
abstract interface class ProfileRepository {
  Future<UserProfile> load(AuthUser user);
  Future<UserProfile> save(UserProfile profile);
}

/// Ім'я та фото зберігаються у Firebase, телефон — у SharedPreferences
/// під ключем `phone_<uid>`.
class AppProfileRepository implements ProfileRepository {
  const AppProfileRepository(this._authRepository, this._storage);

  final AuthRepository _authRepository;
  final KeyValueStorage _storage;

  @override
  Future<UserProfile> load(AuthUser user) async {
    return UserProfile(
      uid: user.uid,
      name: user.displayName,
      email: user.email,
      phone: _storage.getString(_phoneKey(user.uid)) ?? '',
      photoUrl: user.photoUrl,
    );
  }

  @override
  Future<UserProfile> save(UserProfile profile) async {
    final saved = profile.copyWith(
      name: profile.name.trim(),
      phone: profile.phone.trim(),
    );
    await _authRepository.updateProfile(
      name: saved.name,
      photoUrl: saved.photoUrl,
    );
    if (saved.phone.isEmpty) {
      await _storage.remove(_phoneKey(saved.uid));
    } else {
      await _storage.setString(_phoneKey(saved.uid), saved.phone);
    }
    return saved;
  }

  static String _phoneKey(String uid) => 'phone_$uid';
}
