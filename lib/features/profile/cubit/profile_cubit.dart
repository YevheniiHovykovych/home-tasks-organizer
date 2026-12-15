import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/utils/load_status.dart';
import '../../../data/models/auth_user.dart';
import '../../../data/models/picked_photo.dart';
import '../../../data/models/user_profile.dart';
import '../../../data/repositories/auth_failure.dart';
import '../../../data/repositories/media_repository.dart';
import '../../../data/repositories/profile_repository.dart';

/// Незмінний стан профілю користувача.
final class ProfileState {
  const ProfileState({
    this.status = LoadStatus.initial,
    this.profile,
    this.isSaving = false,
    this.isUploading = false,
    this.message,
    this.errorMessage,
  });

  final LoadStatus status;
  final UserProfile? profile;
  final bool isSaving;

  /// Триває завантаження фото у хмарне сховище.
  final bool isUploading;

  /// Одноразове повідомлення про успіх.
  final String? message;
  final String? errorMessage;

  ProfileState copyWith({
    LoadStatus? status,
    UserProfile? profile,
    bool? isSaving,
    bool? isUploading,
    String? message,
    String? errorMessage,
  }) {
    return ProfileState(
      status: status ?? this.status,
      profile: profile ?? this.profile,
      isSaving: isSaving ?? this.isSaving,
      isUploading: isUploading ?? this.isUploading,
      message: message,
      errorMessage: errorMessage,
    );
  }

  @override
  String toString() {
    return 'ProfileState(status: ${status.name}, saving: $isSaving, '
        'uploading: $isUploading, error: $errorMessage)';
  }
}

/// Стежить за профілем, зберігає зміни та завантажує фото. Cubit — спрощений
/// BLoC: замість подій екран викликає методи, а вони викликають `emit`.
class ProfileCubit extends Cubit<ProfileState> {
  ProfileCubit(this._repository, this._media) : super(const ProfileState());

  final ProfileRepository _repository;
  final MediaRepository _media;
  StreamSubscription<UserProfile>? _subscription;
  String? _userId;

  Future<void> watch(AuthUser user) async {
    if (_userId == user.uid && _subscription != null) return;
    _subscription?.cancel();
    _userId = user.uid;
    emit(const ProfileState(status: LoadStatus.loading));
    _subscription = _repository
        .watch(user)
        .listen(
          (profile) =>
              emit(state.copyWith(status: LoadStatus.ready, profile: profile)),
          onError: (Object error, StackTrace stackTrace) {
            addError(error, stackTrace);
            emit(
              const ProfileState(
                status: LoadStatus.failure,
                errorMessage: 'Не вдалося завантажити профіль',
              ),
            );
          },
        );
    try {
      await _repository.ensure(user);
    } catch (error, stackTrace) {
      addError(error, stackTrace);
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

  /// Завантажує нове фото у хмарне сховище та зберігає посилання на нього.
  Future<void> uploadPhoto(PickedPhoto photo) async {
    final current = state.profile;
    if (current == null || state.isUploading) return;
    emit(state.copyWith(isUploading: true));
    try {
      final url = await _media.upload(
        folder: 'avatars/${current.uid}',
        photo: photo,
      );
      final saved = await _repository.save(
        (state.profile ?? current).copyWith(photoUrl: url),
      );
      emit(
        state.copyWith(
          profile: saved,
          isUploading: false,
          message: 'Фото профілю оновлено',
        ),
      );
    } on MediaException catch (error) {
      emit(state.copyWith(isUploading: false, errorMessage: error.message));
    } on AuthFailure catch (failure) {
      emit(state.copyWith(isUploading: false, errorMessage: failure.message));
    } catch (error, stackTrace) {
      addError(error, stackTrace);
      emit(
        state.copyWith(
          isUploading: false,
          errorMessage: 'Не вдалося зберегти фото',
        ),
      );
    }
  }

  void clear() {
    _subscription?.cancel();
    _subscription = null;
    _userId = null;
    emit(const ProfileState());
  }

  @override
  Future<void> close() {
    _subscription?.cancel();
    return super.close();
  }
}
