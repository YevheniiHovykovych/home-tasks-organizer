/// Учасник домогосподарства.
class Member {
  const Member({required this.id, required this.name, this.isAdmin = false});

  /// Відновлює учасника з JSON локального сховища.
  factory Member.fromJson(Map<String, dynamic> json) {
    return Member(
      id: json['id'] as String,
      name: json['name'] as String,
      isAdmin: json['isAdmin'] as bool? ?? false,
    );
  }

  /// Для поточного користувача збігається з `uid` Firebase.
  final String id;
  final String name;
  final bool isAdmin;

  /// Ім'я для списку учасників: «Євгеній (адміністратор)».
  String get displayName => isAdmin ? '$name (адміністратор)' : name;

  String get roleLabel => isAdmin ? 'Адміністратор' : 'Учасник';

  Member copyWith({String? name, bool? isAdmin}) {
    return Member(
      id: id,
      name: name ?? this.name,
      isAdmin: isAdmin ?? this.isAdmin,
    );
  }

  Map<String, dynamic> toJson() => {'id': id, 'name': name, 'isAdmin': isAdmin};
}
