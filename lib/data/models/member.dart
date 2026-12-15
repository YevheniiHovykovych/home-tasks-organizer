/// Учасник домогосподарства.
class Member {
  const Member({
    required this.id,
    required this.name,
    this.isAdmin = false,
    this.photoUrl,
    this.joinedAt,
  });

  /// Відновлює учасника з поля `members.<uid>` документа домогосподарства.
  factory Member.fromMap(String id, Map<String, dynamic> map) {
    return Member(
      id: id,
      name: map['name'] as String? ?? '',
      isAdmin: map['isAdmin'] as bool? ?? false,
      photoUrl: map['photoUrl'] as String?,
      joinedAt: map['joinedAt'] as DateTime?,
    );
  }

  /// Збігається з `uid` користувача Firebase.
  final String id;
  final String name;
  final bool isAdmin;
  final String? photoUrl;
  final DateTime? joinedAt;

  /// Ім'я для списку учасників: «Євгеній (адміністратор)».
  String get displayName => isAdmin ? '$name (адміністратор)' : name;

  String get roleLabel => isAdmin ? 'Адміністратор' : 'Учасник';

  Member copyWith({
    String? name,
    bool? isAdmin,
    String? photoUrl,
    DateTime? joinedAt,
  }) {
    return Member(
      id: id,
      name: name ?? this.name,
      isAdmin: isAdmin ?? this.isAdmin,
      photoUrl: photoUrl ?? this.photoUrl,
      joinedAt: joinedAt ?? this.joinedAt,
    );
  }

  Map<String, dynamic> toMap() => {
    'name': name,
    'isAdmin': isAdmin,
    'photoUrl': photoUrl,
    'joinedAt': joinedAt,
  };
}
