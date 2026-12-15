import '../models/household.dart';
import '../models/member.dart';

/// Очікувана помилка роботи з домогосподарством із текстом для користувача.
class HouseholdException implements Exception {
  const HouseholdException(this.message);

  final String message;

  @override
  String toString() => 'HouseholdException: $message';
}

/// Сервер відмовив у читанні: користувача видалили з домогосподарства або
/// самого домогосподарства вже немає.
class HouseholdAccessLost implements Exception {
  const HouseholdAccessLost();

  @override
  String toString() => 'HouseholdAccessLost';
}

/// Створення, читання, зміна та видалення домогосподарства.
abstract interface class HouseholdRepository {
  /// Ідентифікатор домогосподарства користувача (`null` — його немає).
  Stream<String?> watchHouseholdId(String userId);

  /// Дані домогосподарства та його учасників.
  Stream<Household?> watchHousehold(String householdId);

  /// Повертає ідентифікатор створеного домогосподарства.
  Future<String> create({required String name, required Member owner});

  /// Повертає ідентифікатор домогосподарства. Кидає [HouseholdException],
  /// якщо коду не існує.
  Future<String> join({required String code, required Member member});

  Future<void> rename(String householdId, String name);

  Future<void> removeMember(String householdId, String memberId);

  /// Оновлює ім'я та фото учасника після зміни профілю.
  Future<void> updateMember(String householdId, Member member);

  /// Користувач залишає домогосподарство.
  Future<void> leave(Household household, String userId);
}
