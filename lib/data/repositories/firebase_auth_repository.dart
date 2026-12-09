import 'package:firebase_auth/firebase_auth.dart';

import '../models/auth_user.dart';
import '../services/analytics_service.dart';
import '../services/crash_service.dart';
import 'auth_failure.dart';
import 'auth_repository.dart';

/// Реалізація [AuthRepository] на Firebase Authentication: єдина точка,
/// через яку застосунок спілкується з цим сервісом.
///
/// Назовні повертаються лише власні типи ([AuthUser], [AuthFailure]).
class FirebaseAuthRepository implements AuthRepository {
  FirebaseAuthRepository({FirebaseAuth? auth, AnalyticsService? analytics})
    : _auth = auth ?? FirebaseAuth.instance,
      _analytics = analytics ?? AnalyticsService.instance;

  final FirebaseAuth _auth;
  final AnalyticsService _analytics;

  @override
  Stream<AuthUser?> authStateChanges() {
    return _auth.authStateChanges().map(_toAuthUser);
  }

  @override
  AuthUser? get currentUser => _toAuthUser(_auth.currentUser);

  static AuthUser? _toAuthUser(User? user) {
    if (user == null) return null;
    return AuthUser(
      uid: user.uid,
      email: user.email ?? '',
      displayName: user.displayName ?? '',
      photoUrl: user.photoURL,
    );
  }

  /// Реєстрація: створює обліковий запис і зберігає ім'я в профілі.
  @override
  Future<void> signUp({
    required String name,
    required String email,
    required String password,
  }) {
    return _run('signUp', () async {
      final credential = await _auth.createUserWithEmailAndPassword(
        email: email.trim(),
        password: password,
      );
      final user = credential.user;
      if (user != null) {
        await user.updateDisplayName(name.trim());
        await user.reload();
      }
      await _analytics.logSignUp();
      await _identify(user);
    });
  }

  /// Вхід за електронною поштою та паролем.
  @override
  Future<void> signIn({required String email, required String password}) {
    return _run('signIn', () async {
      final credential = await _auth.signInWithEmailAndPassword(
        email: email.trim(),
        password: password,
      );
      await _analytics.logLogin();
      await _identify(credential.user);
    });
  }

  /// Надсилає лист із посиланням для встановлення нового пароля.
  @override
  Future<void> sendPasswordResetEmail({required String email}) {
    return _run('sendPasswordResetEmail', () async {
      await _auth.sendPasswordResetEmail(email: email.trim());
      await _analytics.logEvent('password_reset_requested');
    });
  }

  /// Вихід з облікового запису.
  @override
  Future<void> signOut() {
    return _run('signOut', () async {
      await _auth.signOut();
      await _analytics.logEvent('logout');
      await _identify(null);
    });
  }

  /// Оновлює профіль: ім'я та (за потреби) посилання на фото.
  @override
  Future<void> updateProfile({required String name, String? photoUrl}) {
    return _run('updateProfile', () async {
      final user = _requireUser();
      final newName = name.trim();
      if (newName != user.displayName) {
        await user.updateDisplayName(newName);
      }
      if (photoUrl != null && photoUrl != user.photoURL) {
        await user.updatePhotoURL(photoUrl);
      }
      await user.reload();
      await _analytics.logEvent('profile_updated');
    });
  }

  /// Зміна пароля. Перед зміною виконується повторна автентифікація
  /// поточним паролем: без неї Firebase може відхилити дію з кодом
  /// `requires-recent-login`.
  @override
  Future<void> changePassword({
    required String currentPassword,
    required String newPassword,
  }) {
    return _run(
      'changePassword',
      () async {
        final user = _requireUser();
        final email = user.email;
        if (email == null) {
          throw const AuthFailure(
            code: 'no-email',
            message: "До акаунта не прив'язано електронну пошту",
          );
        }
        final credential = EmailAuthProvider.credential(
          email: email,
          password: currentPassword,
        );
        await user.reauthenticateWithCredential(credential);
        await user.updatePassword(newPassword);
        await _analytics.logEvent('password_changed');
      },
      // Тут «invalid-credential» означає неправильний ПОТОЧНИЙ пароль,
      // а не неправильну пару «пошта + пароль», як під час входу.
      messages: const {
        'wrong-password': 'Поточний пароль введено неправильно',
        'invalid-credential': 'Поточний пароль введено неправильно',
      },
    );
  }

  User _requireUser() {
    final user = _auth.currentUser;
    if (user == null) {
      throw AuthFailure(
        code: 'no-current-user',
        message: AuthFailure.messageFor('no-current-user'),
      );
    }
    return user;
  }

  /// Прив'язує звіти Crashlytics та Analytics до користувача (за `uid`).
  Future<void> _identify(User? user) async {
    await CrashService.setUser(user?.uid);
    await _analytics.setUserId(user?.uid);
  }

  /// Виконує [action] і перетворює винятки на [AuthFailure].
  ///
  /// - очікувані помилки Firebase (`FirebaseAuthException`) отримують
  ///   зрозумілий текст, звіт у Crashlytics для них не створюється;
  /// - несподівані помилки записуються в Crashlytics як нефатальні.
  Future<T> _run<T>(
    String operation,
    Future<T> Function() action, {
    Map<String, String> messages = const {},
  }) async {
    CrashService.log('auth: $operation');
    try {
      return await action();
    } on AuthFailure {
      rethrow;
    } on FirebaseAuthException catch (error) {
      CrashService.log('auth: $operation -> ${error.code}');
      throw AuthFailure(
        code: error.code,
        message: messages[error.code] ?? AuthFailure.messageFor(error.code),
      );
    } catch (error, stackTrace) {
      await CrashService.recordNonFatal(
        error,
        stackTrace,
        reason: 'AuthRepository.$operation',
      );
      throw const AuthFailure(
        code: 'unknown',
        message: 'Сталася неочікувана помилка. Спробуйте пізніше',
      );
    }
  }
}
