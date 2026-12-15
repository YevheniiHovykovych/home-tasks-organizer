import 'member.dart';

/// Домогосподарство: назва, код запрошення та учасники.
class Household {
  const Household({
    required this.id,
    required this.name,
    required this.inviteCode,
    required this.createdAt,
    required this.members,
  });

  /// Відновлює домогосподарство з документа `households/{id}`. Учасники
  /// зберігаються як словник `uid → поля учасника`, щоб правила доступу
  /// могли перевірити, чи є користувач учасником.
  factory Household.fromMap(String id, Map<String, dynamic> map) {
    final data = map['members'] as Map<String, dynamic>? ?? const {};
    final members = [
      for (final entry in data.entries)
        Member.fromMap(entry.key, entry.value as Map<String, dynamic>),
    ];
    // Словник не гарантує порядку: сортуємо за датою приєднання.
    members.sort(
      (a, b) =>
          (a.joinedAt ?? DateTime(0)).compareTo(b.joinedAt ?? DateTime(0)),
    );
    return Household(
      id: id,
      name: map['name'] as String? ?? '',
      inviteCode: map['inviteCode'] as String? ?? '',
      createdAt: map['createdAt'] as DateTime? ?? DateTime.now(),
      members: members,
    );
  }

  final String id;
  final String name;
  final String inviteCode;
  final DateTime createdAt;
  final List<Member> members;

  Member? memberById(String memberId) {
    for (final member in members) {
      if (member.id == memberId) return member;
    }
    return null;
  }

  /// Ім'я виконавця завдання. Учасника могли вже видалити.
  String memberName(String memberId) {
    return memberById(memberId)?.name ?? 'Не призначено';
  }

  bool isAdmin(String memberId) => memberById(memberId)?.isAdmin ?? false;

  Household copyWith({String? name, List<Member>? members}) {
    return Household(
      id: id,
      name: name ?? this.name,
      inviteCode: inviteCode,
      createdAt: createdAt,
      members: members ?? this.members,
    );
  }

  Map<String, dynamic> toMap() => {
    'name': name,
    'inviteCode': inviteCode,
    'createdAt': createdAt,
    'members': {for (final member in members) member.id: member.toMap()},
  };
}
