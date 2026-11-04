import 'package:flutter/material.dart';

import '../../core/constants/app_dimens.dart';
import '../../core/theme/app_text_styles.dart';
import '../../core/utils/ui_utils.dart';
import '../../core/utils/validators.dart';
import '../../core/widgets/widgets.dart';
import '../../data/repositories/auth_failure.dart';
import '../../data/repositories/auth_repository.dart';
import '../shell/main_shell.dart';

/// Екран «Реєстрація» (макет 01_registration): форма з перевіркою полів
/// і створенням облікового запису в Firebase Authentication.
class RegisterScreen extends StatefulWidget {
  const RegisterScreen({super.key});

  @override
  State<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends State<RegisterScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  final _confirmController = TextEditingController();
  bool _isLoading = false;

  @override
  void dispose() {
    _nameController.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    _confirmController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_isLoading) return;
    if (!_formKey.currentState!.validate()) return;

    FocusScope.of(context).unfocus();
    setState(() => _isLoading = true);
    try {
      await AuthRepository.instance.signUp(
        name: _nameController.text,
        email: _emailController.text,
        password: _passwordController.text,
      );
      if (!mounted) return;
      // Новий користувач ще не має домогосподарства: відкриваємо вкладку
      // «Дім» у стані «створити або приєднатися» (схема навігації).
      MainShell.open(context, initialIndex: 2, hasHousehold: false);
    } on AuthFailure catch (error) {
      if (!mounted) return;
      setState(() => _isLoading = false);
      showAppError(context, error.message);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: const AppTopBar(title: 'Реєстрація'),
      body: SingleChildScrollView(
        padding: AppSpacing.screen,
        child: Form(
          key: _formKey,
          autovalidateMode: AutovalidateMode.onUserInteraction,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: AppSpacing.l,
            children: [
              const Text(
                'Створіть обліковий запис',
                style: AppTextStyles.lead,
              ),
              AppTextField(
                label: "Ім'я",
                controller: _nameController,
                enabled: !_isLoading,
                textInputAction: TextInputAction.next,
                validator: Validators.name,
              ),
              AppTextField(
                label: 'Електронна пошта',
                controller: _emailController,
                enabled: !_isLoading,
                keyboardType: TextInputType.emailAddress,
                textInputAction: TextInputAction.next,
                validator: Validators.email,
              ),
              AppTextField(
                label: 'Пароль',
                controller: _passwordController,
                enabled: !_isLoading,
                obscureText: true,
                textInputAction: TextInputAction.next,
                validator: Validators.password,
              ),
              AppTextField(
                label: 'Підтвердження пароля',
                controller: _confirmController,
                enabled: !_isLoading,
                obscureText: true,
                textInputAction: TextInputAction.done,
                validator: (value) => Validators.confirmPassword(
                  value,
                  _passwordController.text,
                ),
                onSubmitted: _submit,
              ),
              PrimaryButton(
                label: 'Зареєструватися',
                isLoading: _isLoading,
                onPressed: _submit,
              ),
              AppTextLink(
                label: 'Вже є акаунт? Увійти',
                onTap: () {
                  if (!_isLoading) Navigator.of(context).maybePop();
                },
              ),
            ],
          ),
        ),
      ),
    );
  }
}
