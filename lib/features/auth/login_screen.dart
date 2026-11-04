import 'package:flutter/material.dart';

import '../../core/constants/app_dimens.dart';
import '../../core/theme/app_text_styles.dart';
import '../../core/utils/ui_utils.dart';
import '../../core/utils/validators.dart';
import '../../core/widgets/widgets.dart';
import '../../data/repositories/auth_failure.dart';
import '../../data/repositories/auth_repository.dart';
import '../shell/main_shell.dart';
import 'forgot_password_screen.dart';
import 'register_screen.dart';

/// Екран «Вхід» (макет 02_login): форма з перевіркою полів і входом
/// через Firebase Authentication.
///
/// Стан потрібен для контролерів полів, ключа форми та прапорця
/// завантаження [_isLoading].
class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  // Ключ створюється один раз, а не в build(): інакше після кожного
  // перемальовування форма «забувала» б стан своїх полів.
  final _formKey = GlobalKey<FormState>();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  bool _isLoading = false;

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_isLoading) return; // повторне натискання під час запиту ігнорується
    if (!_formKey.currentState!.validate()) return;

    FocusScope.of(context).unfocus();
    setState(() => _isLoading = true);
    try {
      await AuthRepository.instance.signIn(
        email: _emailController.text,
        password: _passwordController.text,
      );
      if (!mounted) return;
      MainShell.open(context);
    } on AuthFailure catch (error) {
      if (!mounted) return;
      setState(() => _isLoading = false);
      showAppError(context, error.message);
    }
  }

  void _openForgotPassword() {
    if (_isLoading) return;
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        settings: const RouteSettings(name: 'forgot_password'),
        builder: (_) => const ForgotPasswordScreen(),
      ),
    );
  }

  void _openRegister() {
    if (_isLoading) return;
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        settings: const RouteSettings(name: 'register'),
        builder: (_) => const RegisterScreen(),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: const AppTopBar(title: 'Вхід'),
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
                textInputAction: TextInputAction.done,
                validator: Validators.loginPassword,
                onSubmitted: _submit,
              ),
              PrimaryButton(
                label: 'Увійти',
                isLoading: _isLoading,
                onPressed: _submit,
              ),
              AppTextLink(
                label: 'Забули пароль?',
                onTap: _openForgotPassword,
              ),
              const Text('— або —', style: AppTextStyles.caption),
              SecondaryButton(
                label: 'Зареєструватися',
                onPressed: _isLoading ? null : _openRegister,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
