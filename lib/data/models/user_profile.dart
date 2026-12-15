/// Профіль користувача (документ `users/{uid}`). Ім'я та фото також
/// дублюються у Firebase Authentication.
class UserProfile {
  const UserProfile({
    required this.uid,
    required this.name,
    this.email = '',
    this.phone = '',
    this.photoUrl,
  });

  final String uid;
  final String name;
  final String email;
  final String phone;
  final String? photoUrl;

  UserProfile copyWith({String? name, String? phone, String? photoUrl}) {
    return UserProfile(
      uid: uid,
      name: name ?? this.name,
      email: email,
      phone: phone ?? this.phone,
      photoUrl: photoUrl ?? this.photoUrl,
    );
  }
}
