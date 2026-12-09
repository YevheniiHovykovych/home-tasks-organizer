/// Користувач, який виконав вхід.
///
/// Власна модель замість `User` із пакета firebase_auth: BLoC-и та екрани
/// не залежать від Firebase, тому їх можна тестувати з підробленим
/// репозиторієм.
class AuthUser {
  const AuthUser({
    required this.uid,
    this.email = '',
    this.displayName = '',
    this.photoUrl,
  });

  final String uid;
  final String email;
  final String displayName;
  final String? photoUrl;

  /// Ім'я для показу, коли в профілі його ще немає.
  String get shownName => displayName.isEmpty ? 'Користувач' : displayName;
}
