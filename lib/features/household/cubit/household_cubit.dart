import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/utils/load_status.dart';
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

/// Стежить за домогосподарством користувача, створює, змінює та залишає
/// його, керує учасниками.
class HouseholdCubit extends Cubit<HouseholdState> {
  HouseholdCubit(this._repository) : super(const HouseholdState());

  final HouseholdRepository _repository;
  AuthUser? _user;
  StreamSubscription<String?>? _idSubscription;
  StreamSubscription<Household?>? _householdSubscription;
  String? _householdId;

  /// Підписується на посилання `users/{uid}.householdId`, а за ним — на
  /// сам документ домогосподарства.
  void watch(AuthUser user) {
    if (_user?.uid == user.uid && _idSubscription != null) return;
    _cancel();
    _user = user;
    emit(const HouseholdState(status: LoadStatus.loading));
    _idSubscription = _repository
        .watchHouseholdId(user.uid)
        .listen(_onHouseholdId, onError: _onIdError);
  }

  void clear() {
    _cancel();
    _user = null;
    emit(const HouseholdState());
  }

  Future<void> create(String name) {
    return _run(
      () async {
        final id = await _repository.create(
          name: name,
          owner: _currentMember(),
        );
        _onHouseholdId(id);
      },
      message: 'Домогосподарство створено',
      action: HouseholdAction.created,
    );
  }

  Future<void> join(String code) {
    return _run(
      () async {
        final id = await _repository.join(code: code, member: _currentMember());
        // Повторне приєднання до того самого дому не змінює профіль,
        // тому підписку відновлюємо явно.
        _onHouseholdId(id);
      },
      message: 'Ви приєдналися до домогосподарства',
      action: HouseholdAction.joined,
    );
  }

  Future<void> leave() async {
    final household = state.household;
    final user = _user;
    if (household == null || user == null) return;
    await _run(
      () => _repository.leave(household, user.uid),
      message: 'Ви залишили домогосподарство',
      action: HouseholdAction.left,
    );
  }

  Future<void> rename(String name) async {
    final household = state.household;
    if (household == null) return;
    await _run(
      () => _repository.rename(household.id, name),
      message: 'Назву змінено',
    );
  }

  Future<void> removeMember(String memberId) async {
    final household = state.household;
    if (household == null || memberId == _user?.uid) return;
    await _run(
      () => _repository.removeMember(household.id, memberId),
      message: 'Учасника видалено',
    );
  }

  /// Оновлює ім'я та фото учасника після зміни профілю. Виконується у фоні,
  /// без індикатора та повідомлень.
  Future<void> syncMember({required String name, String? photoUrl}) async {
    final household = state.household;
    final member = household?.memberById(_user?.uid ?? '');
    if (household == null || member == null) return;
    final samePhoto = photoUrl == null || member.photoUrl == photoUrl;
    if (member.name == name && samePhoto) return;
    try {
      await _repository.updateMember(
        household.id,
        member.copyWith(name: name, photoUrl: photoUrl),
      );
    } catch (error, stackTrace) {
      addError(error, stackTrace);
    }
  }

  void _onHouseholdId(String? householdId) {
    if (_user == null) return; // сеанс уже завершено
    // Уже стежимо за цим домогосподарством.
    if (householdId != null &&
        householdId == _householdId &&
        _householdSubscription != null) {
      return;
    }
    _householdSubscription?.cancel();
    _householdSubscription = null;
    _householdId = householdId;
    if (householdId == null) {
      _emitData(null);
      return;
    }
    if (state.household?.id != householdId) {
      _emitData(null, status: LoadStatus.loading);
    }
    _householdSubscription = _repository.watchHousehold(householdId).listen((
      household,
    ) {
      // Копія з кешу, у якій користувача немає серед учасників, не
      // показується.
      final isMember = household?.memberById(_user?.uid ?? '') != null;
      _emitData(isMember ? household : null);
    }, onError: _onHouseholdError);
  }

  void _onHouseholdError(Object error, StackTrace stackTrace) {
    // Після помилки потік завершується: наступна підписка буде новою.
    _householdSubscription?.cancel();
    _householdSubscription = null;
    if (error is HouseholdAccessLost) {
      emit(
        HouseholdState(
          status: LoadStatus.ready,
          isSubmitting: state.isSubmitting,
          errorMessage: 'Доступ до домогосподарства закрито',
        ),
      );
      return;
    }
    _onIdError(error, stackTrace);
  }

  void _onIdError(Object error, StackTrace stackTrace) {
    addError(error, stackTrace);
    emit(
      const HouseholdState(
        status: LoadStatus.failure,
        errorMessage: 'Не вдалося завантажити домогосподарство',
      ),
    );
  }

  /// Публікує дані з бази, не скасовуючи ознаку виконання дії.
  void _emitData(Household? household, {LoadStatus status = LoadStatus.ready}) {
    emit(
      HouseholdState(
        status: status,
        household: household,
        isSubmitting: state.isSubmitting,
      ),
    );
  }

  Member _currentMember() {
    final user = _user;
    if (user == null) {
      throw const HouseholdException('Сеанс завершено. Увійдіть знову');
    }
    return Member(id: user.uid, name: user.shownName, photoUrl: user.photoUrl);
  }

  Future<void> _run(
    Future<void> Function() operation, {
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
      await operation();
      emit(
        HouseholdState(
          status: state.status,
          household: state.household,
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

  void _cancel() {
    _idSubscription?.cancel();
    _householdSubscription?.cancel();
    _idSubscription = null;
    _householdSubscription = null;
    _householdId = null;
  }

  @override
  Future<void> close() {
    _cancel();
    return super.close();
  }
}
