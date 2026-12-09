import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/utils/load_status.dart';
import '../../../data/models/auth_user.dart';
import '../../../data/models/user_profile.dart';
import '../../../data/repositories/auth_failure.dart';
import '../../../data/repositories/profile_repository.dart';

/// Незмінний стан профілю користувача.
final class ProfileState {
  const ProfileState({
    this.status = LoadStatus.initial,
    this.profile,
    this.isSaving = false,
    this.message,
    this.errorMessage,
  });

  final LoadStatus status;
  final UserProfile? profile;
  final bool isSaving;

  /// Одноразове повідомлення про успіх.
  final String? message;
  final String? errorMessage;

  ProfileState copyWith({
    LoadStatus? status,
    UserProfile? profile,
    bool? isSaving,
    String? message,
    String? errorMessage,
  }) {
    return ProfileState(
      status: status ?? this.status,
      profile: profile ?? this.profile,
      isSaving: isSaving ?? this.isSaving,
      message: message,
      errorMessage: errorMessage,
    );
  }

  @override
  String toString() {
    return 'ProfileState(status: ${status.name}, saving: $isSaving, '
        'error: $errorMessage)';
  }
}

/// Завантажує та редагує профіль. Cubit — спрощений BLoC: замість подій
/// екран викликає методи, а вони викликають `emit`.
class ProfileCubit extends Cubit<ProfileState> {
  ProfileCubit(this._repository) : super(const ProfileState());

  final ProfileRepository _repository;

  Future<void> load(AuthUser user) async {
    emit(const ProfileState(status: LoadStatus.loading));
    try {
      final profile = await _repository.load(user);
      emit(ProfileState(status: LoadStatus.ready, profile: profile));
    } catch (error, stackTrace) {
      addError(error, stackTrace);
      emit(
        const ProfileState(
          status: LoadStatus.failure,
          errorMessage: 'Не вдалося завантажити профіль',
        ),
      );
    }
  }

  Future<void> save({
    required String name,
    required String phone,
    String? photoUrl,
  }) async {
    final current = state.profile;
    if (current == null || state.isSaving) return;
    emit(state.copyWith(isSaving: true));
    try {
      final saved = await _repository.save(
        current.copyWith(name: name, phone: phone, photoUrl: photoUrl),
      );
      emit(
        state.copyWith(
          profile: saved,
          isSaving: false,
          message: 'Профіль оновлено',
        ),
      );
    } on AuthFailure catch (failure) {
      emit(state.copyWith(isSaving: false, errorMessage: failure.message));
    } catch (error, stackTrace) {
      addError(error, stackTrace);
      emit(
        state.copyWith(
          isSaving: false,
          errorMessage: 'Не вдалося зберегти профіль',
        ),
      );
    }
  }

  void clear() => emit(const ProfileState());
}
