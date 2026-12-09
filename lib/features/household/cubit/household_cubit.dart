import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/utils/load_status.dart';
import '../../../data/demo_data.dart';
import '../../../data/models/auth_user.dart';
import '../../../data/models/household.dart';
import '../../../data/models/member.dart';
import '../../../data/repositories/household_repository.dart';

/// Дія користувача, після якої змінюються й інші дані застосунку.
enum HouseholdAction { created, joined, left }

/// Незмінний стан домогосподарства.
final class HouseholdState {
  const HouseholdState({
    this.status = LoadStatus.initial,
    this.household,
    this.isSubmitting = false,
    this.message,
    this.errorMessage,
    this.lastAction,
  });

  final LoadStatus status;

  /// `null` — користувач не має домогосподарства.
  final Household? household;
  final bool isSubmitting;
  final String? message;
  final String? errorMessage;
  final HouseholdAction? lastAction;

  bool get hasHousehold => household != null;

  @override
  String toString() {
    return 'HouseholdState(status: ${status.name}, '
        'household: ${household?.name}, error: $errorMessage)';
  }
}

/// Створення, редагування та залишення домогосподарства, керування
/// учасниками.
class HouseholdCubit extends Cubit<HouseholdState> {
  HouseholdCubit(this._repository) : super(const HouseholdState());

  final HouseholdRepository _repository;
  AuthUser? _user;

  Future<void> load(AuthUser user, {required bool seedDemo}) async {
    _user = user;
    emit(const HouseholdState(status: LoadStatus.loading));
    try {
      final household = await _repository.load(
        user.uid,
        seed: () => seedDemo ? DemoData.household(user) : null,
      );
      emit(HouseholdState(status: LoadStatus.ready, household: household));
    } catch (error, stackTrace) {
      addError(error, stackTrace);
      emit(
        const HouseholdState(
          status: LoadStatus.failure,
          errorMessage: 'Не вдалося завантажити домогосподарство',
        ),
      );
    }
  }

  void clear() {
    _user = null;
    emit(const HouseholdState());
  }

  Future<void> create(String name) {
    return _run(
      () => _repository.create(name: name, owner: _currentMember()),
      message: 'Домогосподарство створено',
      action: HouseholdAction.created,
    );
  }

  Future<void> join(String code) {
    return _run(
      () => _repository.join(code: code, member: _currentMember()),
      message: 'Ви приєдналися до домогосподарства',
      action: HouseholdAction.joined,
    );
  }

  Future<void> leave() {
    return _run(
      () async {
        await _repository.leave();
        return null;
      },
      message: 'Ви залишили домогосподарство',
      action: HouseholdAction.left,
    );
  }

  Future<void> rename(String name) async {
    final household = state.household;
    if (household == null) return;
    await _run(
      () => _repository.save(household.copyWith(name: name.trim())),
      message: 'Назву змінено',
    );
  }

  Future<void> removeMember(String memberId) async {
    final household = state.household;
    if (household == null || memberId == _user?.uid) return;
    final members = [
      for (final member in household.members)
        if (member.id != memberId) member,
    ];
    await _run(
      () => _repository.save(household.copyWith(members: members)),
      message: 'Учасника видалено',
    );
  }

  /// Оновлює ім'я учасника після зміни профілю.
  Future<void> renameMember(String memberId, String name) async {
    final household = state.household;
    final member = household?.memberById(memberId);
    if (household == null || member == null || member.name == name) return;
    final members = [
      for (final item in household.members)
        item.id == memberId ? item.copyWith(name: name) : item,
    ];
    await _run(
      () => _repository.save(household.copyWith(members: members)),
    );
  }

  Member _currentMember() {
    final user = _user;
    if (user == null) {
      throw const HouseholdException('Сеанс завершено. Увійдіть знову');
    }
    return Member(id: user.uid, name: user.shownName);
  }

  Future<void> _run(
    Future<Household?> Function() operation, {
    String? message,
    HouseholdAction? action,
  }) async {
    if (state.isSubmitting) return;
    emit(
      HouseholdState(
        status: state.status,
        household: state.household,
        isSubmitting: true,
      ),
    );
    try {
      final household = await operation();
      emit(
        HouseholdState(
          status: LoadStatus.ready,
          household: household,
          message: message,
          lastAction: action,
        ),
      );
    } on HouseholdException catch (error) {
      _fail(error.message);
    } catch (error, stackTrace) {
      addError(error, stackTrace);
      _fail('Не вдалося зберегти зміни');
    }
  }

  void _fail(String message) {
    emit(
      HouseholdState(
        status: state.status,
        household: state.household,
        errorMessage: message,
      ),
    );
  }
}
