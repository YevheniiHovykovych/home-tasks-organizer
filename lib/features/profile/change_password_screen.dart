import 'package:flutter/material.dart';

import '../../core/constants/app_dimens.dart';
import '../../core/utils/ui_utils.dart';
import '../../core/utils/validators.dart';
import '../../core/widgets/widgets.dart';
import '../../data/repositories/auth_failure.dart';
import '../../data/repositories/auth_repository.dart';
import '../auth/auth_gate.dart';

/// Екран «Зміна пароля» (відкривається кнопкою «Змінити пароль» у профілі).
///
/// Спершу виконується повторна автентифікація поточним паролем, потім
/// встановлюється новий (Firebase вимагає «свіжого» входу для цієї дії).
class ChangePasswordScreen extends StatefulWidget {
  const ChangePasswordScreen({super.key});

  @override
  State<ChangePasswordScreen> createState() => _ChangePasswordScreenState();
}

class _ChangePasswordScreenState extends State<ChangePasswordScreen> {
  final _formKey = GlobalKey<FormState>();
  final _currentController = TextEditingController();
  final _newController = TextEditingController();
  final _confirmController = TextEditingController();
  bool _isLoading = false;

  @override
  void dispose() {
    _currentController.dispose();
    _newController.dispose();
    _confirmController.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (_isLoading) return;
    if (!_formKey.currentState!.validate()) return;

    FocusScope.of(context).unfocus();
    setState(() => _isLoading = true);
    try {
      await AuthRepository.instance.changePassword(
        currentPassword: _currentController.text,
        newPassword: _newController.text,
      );
      if (!mounted) return;
      showAppMessage(context, 'Пароль успішно змінено');
      Navigator.of(context).pop();
    } on AuthFailure catch (error) {
      if (!mounted) return;
      setState(() => _isLoading = false);
      showAppError(context, error.message);
      if (error.requiresRecentLogin) await _signOutAndRestart();
    }
  }

  /// Сеанс застарів: виходимо з акаунта, щоб користувач увійшов знову.
  Future<void> _signOutAndRestart() async {
    try {
      await AuthRepository.instance.signOut();
    } on AuthFailure {
      return;
    }
    if (!mounted) return;
    AuthGate.open(context);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: const AppTopBar(title: 'Зміна пароля', showBack: true),
      body: SingleChildScrollView(
        padding: AppSpacing.screen,
        child: Form(
          key: _formKey,
          autovalidateMode: AutovalidateMode.onUserInteraction,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: AppSpacing.l,
            children: [
              AppTextField(
                label: 'Поточний пароль',
                controller: _currentController,
                enabled: !_isLoading,
                obscureText: true,
                textInputAction: TextInputAction.next,
                validator: Validators.loginPassword,
              ),
              AppTextField(
                label: 'Новий пароль',
                controller: _newController,
                enabled: !_isLoading,
                obscureText: true,
                textInputAction: TextInputAction.next,
                validator: (value) =>
                    Validators.password(value) ??
                    Validators.differentFrom(value, _currentController.text),
              ),
              AppTextField(
                label: 'Підтвердження нового пароля',
                controller: _confirmController,
                enabled: !_isLoading,
                obscureText: true,
                textInputAction: TextInputAction.done,
                validator: (value) =>
                    Validators.confirmPassword(value, _newController.text),
                onSubmitted: _save,
              ),
              PrimaryButton(
                label: 'Зберегти пароль',
                isLoading: _isLoading,
                onPressed: _save,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
