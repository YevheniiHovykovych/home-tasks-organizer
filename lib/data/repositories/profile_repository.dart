import '../models/auth_user.dart';
import '../models/user_profile.dart';

/// Профіль користувача в хмарній базі даних.
abstract interface class ProfileRepository {
  /// Створює документ користувача, якщо його ще немає.
  Future<void> ensure(AuthUser user);

  Stream<UserProfile> watch(AuthUser user);

  Future<UserProfile> save(UserProfile profile);
}
