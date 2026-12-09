import 'dart:math';

import '../../core/utils/id_generator.dart';
import '../demo_data.dart';
import '../models/household.dart';
import '../models/member.dart';
import '../storage/json_storage.dart';
import '../storage/local_list_store.dart';

/// Очікувана помилка роботи з домогосподарством із текстом для користувача.
class HouseholdException implements Exception {
  const HouseholdException(this.message);

  final String message;

  @override
  String toString() => 'HouseholdException: $message';
}

/// Створення, читання, зміна та видалення домогосподарства користувача.
abstract interface class HouseholdRepository {
  /// Повертає домогосподарство або `null`, якщо користувач його не має.
  /// Якщо даних ще немає зовсім, записує результат [seed].
  Future<Household?> load(
    String userId, {
    required Household? Function() seed,
  });

  Future<Household> create({required String name, required Member owner});

  /// Кидає [HouseholdException], якщо коду не існує.
  Future<Household> join({required String code, required Member member});

  Future<Household> save(Household household);

  /// Користувач залишає домогосподарство.
  Future<void> leave();
}

/// Зберігає домогосподарство у файлі `<uid>_household.json`. Сервера ще
/// немає, тому приєднатися можна лише до демонстраційного домогосподарства
/// за кодом [DemoData.inviteCode].
class LocalHouseholdRepository implements HouseholdRepository {
  LocalHouseholdRepository(this._storage, {Random? random, this.reportError})
    : _random = random ?? Random();

  static const String _alphabet = 'ABCDEFGHJKLMNPQRSTUVWXYZ23456789';

  final JsonStorage _storage;
  final Random _random;
  final ErrorReporter? reportError;
  String _userId = '';

  @override
  Future<Household?> load(
    String userId, {
    required Household? Function() seed,
  }) async {
    _userId = userId;
    try {
      final json = await _storage.read(_key);
      if (json is Map<String, dynamic>) {
        final data = json['household'] as Map<String, dynamic>?;
        return data == null ? null : Household.fromJson(data);
      }
    } catch (error, stackTrace) {
      reportError?.call(error, stackTrace, 'LocalHouseholdRepository.load');
    }
    final initial = seed();
    await _write(initial);
    return initial;
  }

  @override
  Future<Household> create({required String name, required Member owner}) {
    return save(
      Household(
        id: newId(),
        name: name.trim(),
        inviteCode: '${_randomCode(4)}-${_randomCode(3)}',
        createdAt: DateTime.now(),
        members: [owner.copyWith(isAdmin: true)],
      ),
    );
  }

  @override
  Future<Household> join({required String code, required Member member}) async {
    if (code.trim().toUpperCase() != DemoData.inviteCode) {
      throw const HouseholdException(
        'Домогосподарство з таким кодом не знайдено',
      );
    }
    return save(DemoData.joinedHousehold(member));
  }

  @override
  Future<Household> save(Household household) async {
    await _write(household);
    return household;
  }

  @override
  Future<void> leave() => _write(null);

  String get _key => '${_userId}_household';

  // «Немає домогосподарства» теж записується (як null), щоб відрізнити
  // цей випадок від першого запуску.
  Future<void> _write(Household? household) {
    return _storage.write(_key, {'household': household?.toJson()});
  }

  String _randomCode(int length) {
    return List.generate(
      length,
      (_) => _alphabet[_random.nextInt(_alphabet.length)],
    ).join();
  }
}
