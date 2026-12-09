import '../models/auth_user.dart';

/// Контракт автентифікації. BLoC залежить лише від цього інтерфейсу, а не
/// від Firebase: у застосунку підставляється `FirebaseAuthRepository`,
/// у тестах — підроблена реалізація.
///
/// Методи, що змінюють стан, у разі невдачі кидають `AuthFailure`.
abstract interface class AuthRepository {
  /// Потік змін стану автентифікації: перша подія містить користувача
  /// з відновленого сеансу (або `null`).
  Stream<AuthUser?> authStateChanges();

  /// Поточний користувач або `null`, якщо вхід не виконано.
  AuthUser? get currentUser;

  Future<void> signUp({
    required String name,
    required String email,
    required String password,
  });

  Future<void> signIn({required String email, required String password});

  Future<void> sendPasswordResetEmail({required String email});

  Future<void> signOut();

  Future<void> updateProfile({required String name, String? photoUrl});

  Future<void> changePassword({
    required String currentPassword,
    required String newPassword,
  });
}
