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

  factory Household.fromJson(Map<String, dynamic> json) {
    return Household(
      id: json['id'] as String,
      name: json['name'] as String,
      inviteCode: json['inviteCode'] as String,
      createdAt: DateTime.parse(json['createdAt'] as String),
      members: [
        for (final member in json['members'] as List<dynamic>)
          Member.fromJson(member as Map<String, dynamic>),
      ],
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

  Map<String, dynamic> toJson() => {
    'id': id,
    'name': name,
    'inviteCode': inviteCode,
    'createdAt': createdAt.toIso8601String(),
    'members': [for (final member in members) member.toJson()],
  };
}
