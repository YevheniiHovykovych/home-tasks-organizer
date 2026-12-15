import 'dart:async';
import 'dart:math';

import 'package:cloud_firestore/cloud_firestore.dart';

import '../firestore/firestore_utils.dart';
import '../models/household.dart';
import '../models/member.dart';
import 'household_repository.dart';

/// Реалізація [HouseholdRepository] на Cloud Firestore:
/// `households/{id}` — домогосподарства, `invites/{код}` — коди запрошення,
/// `users/{uid}.householdId` — домогосподарство користувача.
class FirestoreHouseholdRepository implements HouseholdRepository {
  FirestoreHouseholdRepository({FirebaseFirestore? firestore, Random? random})
    : _db = firestore ?? FirebaseFirestore.instance,
      _random = random ?? Random.secure();

  static const String _alphabet = 'ABCDEFGHJKLMNPQRSTUVWXYZ23456789';
  static const String _offline =
      "Немає з'єднання з інтернетом. Перевірте мережу й повторіть";

  final FirebaseFirestore _db;
  final Random _random;

  CollectionReference<Map<String, dynamic>> get _households =>
      _db.collection('households');

  CollectionReference<Map<String, dynamic>> get _invites =>
      _db.collection('invites');

  DocumentReference<Map<String, dynamic>> _user(String userId) =>
      _db.collection('users').doc(userId);

  @override
  Stream<String?> watchHouseholdId(String userId) {
    return _user(userId)
        .snapshots()
        .map((snapshot) => snapshot.data()?['householdId'] as String?)
        .distinct();
  }

  @override
  Stream<Household?> watchHousehold(String householdId) {
    return _households
        .doc(householdId)
        .snapshots()
        .map((snapshot) {
          final data = snapshot.data();
          return data == null
              ? null
              : Household.fromMap(snapshot.id, dartData(data));
        })
        .handleError(
          (Object _) => throw const HouseholdAccessLost(),
          test: (error) =>
              error is FirebaseException && error.code == 'permission-denied',
        );
  }

  @override
  Future<String> create({required String name, required Member owner}) {
    return _guard(() async {
      final document = _households.doc();
      final code = await _freeCode();
      final now = DateTime.now();
      final household = Household(
        id: document.id,
        name: name.trim(),
        inviteCode: code,
        createdAt: now,
        members: [owner.copyWith(isAdmin: true, joinedAt: now)],
      );
      // Пакет: обидва документи записуються разом або не записуються зовсім.
      final batch = _db.batch()
        ..set(document, household.toMap())
        ..set(_invites.doc(code), {
          'householdId': document.id,
          'createdBy': owner.id,
          'createdAt': now,
        });
      await batch.commit();
      // Посилання в профілі записується лише після підтвердження сервером,
      // інакше застосунок почав би читати ще не створений документ.
      await _user(
        owner.id,
      ).set({'householdId': document.id}, SetOptions(merge: true));
      return document.id;
    });
  }

  @override
  Future<String> join({required String code, required Member member}) {
    return _guard(() async {
      final normalized = code.trim().toUpperCase();
      final invite = await _invites
          .doc(normalized)
          .get(const GetOptions(source: Source.server));
      final householdId = invite.data()?['householdId'] as String?;
      if (householdId == null) {
        throw const HouseholdException(
          'Домогосподарство з таким кодом не знайдено',
        );
      }
      final newMember = member.copyWith(
        isAdmin: false,
        joinedAt: DateTime.now(),
      );
      // Правила доступу дозволяють приєднання, лише якщо joinCode збігається
      // з кодом запрошення домогосподарства.
      await _households.doc(householdId).update({
        'members.${member.id}': newMember.toMap(),
        'joinCode': normalized,
      });
      await _user(
        member.id,
      ).set({'householdId': householdId}, SetOptions(merge: true));
      return householdId;
    });
  }

  @override
  Future<void> rename(String householdId, String name) {
    return _guard(
      () => settle(_households.doc(householdId).update({'name': name.trim()})),
    );
  }

  @override
  Future<void> removeMember(String householdId, String memberId) {
    return _guard(
      () => settle(
        _households.doc(householdId).update({
          'members.$memberId': FieldValue.delete(),
        }),
      ),
    );
  }

  @override
  Future<void> updateMember(String householdId, Member member) {
    return _guard(
      () => settle(
        _households.doc(householdId).update({
          'members.${member.id}.name': member.name,
          'members.${member.id}.photoUrl': member.photoUrl,
        }),
      ),
    );
  }

  @override
  Future<void> leave(Household household, String userId) {
    return _guard(() async {
      final document = _households.doc(household.id);
      final others = [
        for (final member in household.members)
          if (member.id != userId) member,
      ];
      final batch = _db.batch()
        ..set(_user(userId), {'householdId': null}, SetOptions(merge: true));
      if (others.isEmpty) {
        // Останній учасник: видаляємо завдання, код і домогосподарство.
        final tasks = await document.collection('tasks').get();
        for (final task in tasks.docs) {
          batch.delete(task.reference);
        }
        batch
          ..delete(_invites.doc(household.inviteCode))
          ..delete(document);
      } else {
        batch.update(document, {
          'members.$userId': FieldValue.delete(),
          // Без адміністратора не залишаємо: ним стає найдавніший учасник.
          if (!others.any((member) => member.isAdmin))
            'members.${others.first.id}.isAdmin': true,
        });
      }
      await settle(batch.commit());
    });
  }

  /// Випадковий код виду `A7K9-QX2`, якого ще немає в колекції `invites`.
  Future<String> _freeCode() async {
    while (true) {
      final code = '${_randomPart(4)}-${_randomPart(3)}';
      final invite = await _invites
          .doc(code)
          .get(const GetOptions(source: Source.server));
      if (!invite.exists) return code;
    }
  }

  String _randomPart(int length) {
    return List.generate(
      length,
      (_) => _alphabet[_random.nextInt(_alphabet.length)],
    ).join();
  }

  /// Перетворює помилки Firestore на [HouseholdException] з українським
  /// текстом.
  Future<T> _guard<T>(Future<T> Function() action) async {
    try {
      return await action().timeout(const Duration(seconds: 15));
    } on TimeoutException {
      throw const HouseholdException(_offline);
    } on FirebaseException catch (error) {
      throw HouseholdException(switch (error.code) {
        'unavailable' => _offline,
        'permission-denied' => 'Доступ заборонено правилами бази даних',
        _ => 'Помилка бази даних (${error.code})',
      });
    }
  }
}
