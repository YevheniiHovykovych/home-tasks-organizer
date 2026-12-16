import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../core/config/app_config.dart';
import '../../core/constants/app_colors.dart';
import '../../core/constants/app_dimens.dart';
import '../../core/theme/app_text_styles.dart';
import '../../core/utils/load_status.dart';
import '../../core/utils/photo_picker.dart';
import '../../core/utils/ui_utils.dart';
import '../../core/utils/validators.dart';
import '../../core/widgets/widgets.dart';
import '../../data/models/user_profile.dart';
import '../../data/services/crash_service.dart';
import '../auth/bloc/auth_bloc.dart';
import '../auth/bloc/auth_event.dart';
import 'change_password_screen.dart';
import 'cubit/profile_cubit.dart';
import 'photo_picker_sheet.dart';
import 'settings_section.dart';

/// Екран «Профіль» (макет 07_profile): перегляд і редагування даних
/// користувача, налаштування, зміна пароля, вихід.
class ProfileScreen extends StatelessWidget {
  const ProfileScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: const AppTopBar(title: 'Профіль'),
      body: BlocConsumer<ProfileCubit, ProfileState>(
        listenWhen: (previous, current) =>
            current.message != null || current.errorMessage != null,
        listener: (context, state) {
          final error = state.errorMessage;
          final message = state.message;
          if (error != null) {
            showAppError(context, error);
          } else if (message != null) {
            showAppMessage(context, message);
          }
        },
        builder: (context, state) {
          final profile = state.profile;
          if (profile == null) {
            return state.status == LoadStatus.failure
                ? const StateMessage(
                    icon: Icons.error_outline,
                    text: 'Не вдалося завантажити профіль',
                  )
                : const Center(child: CircularProgressIndicator());
          }
          // Ключ за uid: для іншого користувача форма створюється заново.
          return _ProfileForm(
            key: ValueKey(profile.uid),
            profile: profile,
            isSaving: state.isSaving,
            isUploading: state.isUploading,
          );
        },
      ),
    );
  }
}

class _ProfileForm extends StatefulWidget {
  const _ProfileForm({
    super.key,
    required this.profile,
    required this.isSaving,
    required this.isUploading,
  });

  final UserProfile profile;
  final bool isSaving;
  final bool isUploading;

  @override
  State<_ProfileForm> createState() => _ProfileFormState();
}

class _ProfileFormState extends State<_ProfileForm> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _nameController;
  late final TextEditingController _phoneController;
  String? _photoUrl;

  @override
  void initState() {
    super.initState();
    _nameController = TextEditingController(text: widget.profile.name);
    _phoneController = TextEditingController(text: widget.profile.phone);
    _photoUrl = widget.profile.photoUrl;
  }

  /// Профіль у базі змінився (наприклад, на іншому пристрої): оновлюємо
  /// поля, які користувач тут не редагував.
  @override
  void didUpdateWidget(_ProfileForm oldWidget) {
    super.didUpdateWidget(oldWidget);
    final old = oldWidget.profile;
    final profile = widget.profile;
    if (old.name != profile.name && _nameController.text == old.name) {
      _nameController.text = profile.name;
    }
    if (old.phone != profile.phone && _phoneController.text == old.phone) {
      _phoneController.text = profile.phone;
    }
    if (old.photoUrl != profile.photoUrl) _photoUrl = profile.photoUrl;
  }

  @override
  void dispose() {
    _nameController.dispose();
    _phoneController.dispose();
    super.dispose();
  }

  Future<void> _pickPhoto() async {
    final choice = await PhotoPickerSheet.show(context, currentUrl: _photoUrl);
    if (choice == null || !mounted) return;
    switch (choice) {
      // Готовий аватар або посилання: зберігається кнопкою «Зберегти зміни».
      case PhotoUrlChoice(:final url):
        setState(() => _photoUrl = url);
        showAppMessage(context, 'Фото вибрано. Натисніть «Зберегти зміни»');
      // Файл із пристрою: одразу завантажується у хмарне сховище.
      case PhotoSourceChoice(:final source):
        final cubit = context.read<ProfileCubit>();
        try {
          final photo = await pickPhoto(source);
          if (photo != null) await cubit.uploadPhoto(photo);
        } on PlatformException {
          if (mounted) {
            showAppError(context, 'Не вдалося відкрити галерею чи камеру');
          }
        }
    }
  }

  void _save() {
    if (!_formKey.currentState!.validate()) return;
    FocusScope.of(context).unfocus();
    context.read<ProfileCubit>().save(
      name: _nameController.text,
      phone: _phoneController.text,
      photoUrl: _photoUrl,
    );
  }

  void _openChangePassword() {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        settings: const RouteSettings(name: 'change_password'),
        builder: (_) => const ChangePasswordScreen(),
      ),
    );
  }

  Future<void> _signOut() async {
    final confirmed = await showConfirmDialog(
      context,
      title: 'Вийти з акаунта?',
      message: 'Для повторного входу знадобляться пошта й пароль.',
      confirmLabel: 'Вийти',
    );
    if (!confirmed || !mounted) return;
    context.read<AuthBloc>().add(const AuthLogoutRequested());
  }

  /// Тест Crashlytics: нефатальна помилка (застосунок працює далі).
  void _recordNonFatal() {
    CrashService.recordNonFatal(
      Exception('Тестова нефатальна помилка (лабораторна №4)'),
      StackTrace.current,
      reason: 'Ручна перевірка Crashlytics',
    );
    showAppMessage(context, 'Нефатальну помилку записано');
  }

  @override
  Widget build(BuildContext context) {
    final isSaving = widget.isSaving;
    final isUploading = widget.isUploading;
    final profile = widget.profile;

    return SingleChildScrollView(
      padding: AppSpacing.screen,
      child: Form(
        key: _formKey,
        autovalidateMode: AutovalidateMode.onUserInteraction,
        child: Column(
          spacing: AppSpacing.m,
          children: [
            UserAvatar(size: 96, imageUrl: _photoUrl),
            Text(
              profile.name.isEmpty ? 'Користувач' : profile.name,
              style: AppTextStyles.heading,
            ),
            Text(profile.email, style: AppTextStyles.bodyMuted),
            if (isUploading)
              const SizedBox(width: 160, child: LinearProgressIndicator())
            else
              AppTextLink(label: 'Змінити фото', onTap: _pickPhoto),
            AppTextField(
              label: "Ім'я",
              controller: _nameController,
              enabled: !isSaving,
              textInputAction: TextInputAction.next,
              validator: Validators.name,
            ),
            AppTextField(
              label: 'Телефон',
              controller: _phoneController,
              enabled: !isSaving,
              hint: '+380 00 000 00 00',
              keyboardType: TextInputType.phone,
              textInputAction: TextInputAction.done,
              validator: Validators.phone,
            ),
            PrimaryButton(
              label: 'Зберегти зміни',
              isLoading: isSaving,
              onPressed: _save,
            ),
            const Divider(height: AppSpacing.l * 2),
            const SettingsSection(),
            const Divider(height: AppSpacing.l * 2),
            SecondaryButton(
              label: 'Змінити пароль',
              onPressed: isSaving ? null : _openChangePassword,
            ),
            SecondaryButton(
              label: 'Вийти з акаунта',
              color: AppColors.error,
              onPressed: isSaving ? null : _signOut,
            ),
            const Divider(height: AppSpacing.l * 2),
            const Text(
              'Перевірка Crashlytics (лабораторна №4)',
              style: AppTextStyles.caption,
            ),
            SecondaryButton(
              label: 'Записати нефатальну помилку',
              onPressed: _recordNonFatal,
            ),
            SecondaryButton(
              label: 'Згенерувати тестовий збій',
              color: AppColors.error,
              // Необроблений виняток потрапляє у FlutterError.onError
              // й надсилається до Crashlytics як фатальна помилка.
              onPressed: () => throw StateError(
                'Тестовий збій для Crashlytics (лабораторна №4)',
              ),
            ),
            // Показує dev/prod-конфігурацію поточного запуску (лабораторна №7).
            if (AppConfig.current.showEnvironmentBadge) ...[
              const Divider(height: AppSpacing.l * 2),
              const EnvironmentInfo(),
            ],
          ],
        ),
      ),
    );
  }
}
