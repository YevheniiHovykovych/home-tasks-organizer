import 'package:flutter/material.dart';

import '../../core/constants/app_colors.dart';
import '../../core/constants/app_dimens.dart';
import '../../core/theme/app_text_styles.dart';
import '../../core/utils/ui_utils.dart';
import '../../core/utils/validators.dart';
import '../../core/widgets/widgets.dart';
import '../../data/repositories/auth_failure.dart';
import '../../data/repositories/auth_repository.dart';
import '../../data/services/crash_service.dart';
import '../auth/auth_gate.dart';
import 'change_password_screen.dart';
import 'photo_picker_sheet.dart';

/// Екран «Профіль» (макет 07_profile): дані користувача з Firebase
/// Authentication, зміна імені та фото, зміна пароля, вихід з акаунта.
class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _nameController;
  final _phoneController = TextEditingController();
  String? _photoUrl;
  bool _isSaving = false;

  @override
  void initState() {
    super.initState();
    final user = AuthRepository.instance.currentUser;
    _nameController = TextEditingController(text: user?.displayName ?? '');
    _photoUrl = user?.photoURL;
  }

  @override
  void dispose() {
    _nameController.dispose();
    _phoneController.dispose();
    super.dispose();
  }

  Future<void> _pickPhoto() async {
    final url = await PhotoPickerSheet.show(context, currentUrl: _photoUrl);
    if (url == null || !mounted) return;
    setState(() => _photoUrl = url);
    showAppMessage(context, 'Фото вибрано. Натисніть «Зберегти зміни»');
  }

  Future<void> _save() async {
    if (_isSaving) return;
    if (!_formKey.currentState!.validate()) return;

    FocusScope.of(context).unfocus();
    setState(() => _isSaving = true);
    try {
      // Ім'я та фото зберігаються у Firebase Authentication. Телефон
      // перевіряється, але поки що ніде не зберігається: його запис
      // з'явиться разом із Firestore у наступній лабораторній роботі.
      await AuthRepository.instance.updateProfile(
        name: _nameController.text,
        photoUrl: _photoUrl,
      );
      if (!mounted) return;
      showAppMessage(context, 'Профіль оновлено');
    } on AuthFailure catch (error) {
      if (!mounted) return;
      showAppError(context, error.message);
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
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
    try {
      await AuthRepository.instance.signOut();
      if (!mounted) return;
      AuthGate.open(context);
    } on AuthFailure catch (error) {
      if (!mounted) return;
      showAppError(context, error.message);
    }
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
    // Дані беремо з репозиторію: після updateProfile екран перемальовується
    // й показує актуальні ім'я та пошту.
    final user = AuthRepository.instance.currentUser;
    final displayName = user?.displayName;
    final shownName = (displayName == null || displayName.isEmpty)
        ? 'Користувач'
        : displayName;

    return Scaffold(
      appBar: const AppTopBar(title: 'Профіль'),
      body: SingleChildScrollView(
        padding: AppSpacing.screen,
        child: Form(
          key: _formKey,
          autovalidateMode: AutovalidateMode.onUserInteraction,
          child: Column(
            spacing: AppSpacing.m,
            children: [
              UserAvatar(size: 96, imageUrl: _photoUrl),
              Text(shownName, style: AppTextStyles.heading),
              Text(user?.email ?? '', style: AppTextStyles.bodyMuted),
              AppTextLink(label: 'Змінити фото', onTap: _pickPhoto),
              AppTextField(
                label: "Ім'я",
                controller: _nameController,
                enabled: !_isSaving,
                textInputAction: TextInputAction.next,
                validator: Validators.name,
              ),
              AppTextField(
                label: 'Телефон',
                controller: _phoneController,
                enabled: !_isSaving,
                hint: '+380 00 000 00 00',
                keyboardType: TextInputType.phone,
                textInputAction: TextInputAction.done,
                validator: Validators.phone,
              ),
              SecondaryButton(
                label: 'Змінити пароль',
                onPressed: _isSaving ? null : _openChangePassword,
              ),
              PrimaryButton(
                label: 'Зберегти зміни',
                isLoading: _isSaving,
                onPressed: _save,
              ),
              SecondaryButton(
                label: 'Вийти з акаунта',
                color: AppColors.error,
                onPressed: _isSaving ? null : _signOut,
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
            ],
          ),
        ),
      ),
    );
  }
}
