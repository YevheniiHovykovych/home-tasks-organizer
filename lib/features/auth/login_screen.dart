import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../core/constants/app_dimens.dart';
import '../../core/theme/app_text_styles.dart';
import '../../core/utils/validators.dart';
import '../../core/widgets/widgets.dart';
import 'bloc/auth_bloc.dart';
import 'bloc/auth_event.dart';
import 'bloc/auth_state.dart';
import 'forgot_password_screen.dart';
import 'register_screen.dart';

/// Екран «Вхід» (макет 02_login): форма з перевіркою полів.
///
/// Локальний (ефемерний) стан — лише контролери полів і ключ форми.
/// Прапорець завантаження та результат входу — у [AuthBloc].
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

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  /// Екран лише повідомляє про намір увійти — результат обробить BLoC.
  void _submit() {
    if (!_formKey.currentState!.validate()) return;
    FocusScope.of(context).unfocus();
    context.read<AuthBloc>().add(
      AuthLoginRequested(
        email: _emailController.text,
        password: _passwordController.text,
      ),
    );
  }

  bool get _isBusy => context.read<AuthBloc>().state.isSubmitting;

  void _openForgotPassword() {
    if (_isBusy) return;
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        settings: const RouteSettings(name: 'forgot_password'),
        builder: (_) => const ForgotPasswordScreen(),
      ),
    );
  }

  void _openRegister() {
    if (_isBusy) return;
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
          // Перемальовується лише коли змінюється прапорець запиту.
          child: BlocBuilder<AuthBloc, AuthState>(
            buildWhen: (previous, current) =>
                previous.isSubmitting != current.isSubmitting,
            builder: (context, state) {
              final isLoading = state.isSubmitting;
              return Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                spacing: AppSpacing.l,
                children: [
                  AppTextField(
                    label: 'Електронна пошта',
                    controller: _emailController,
                    enabled: !isLoading,
                    keyboardType: TextInputType.emailAddress,
                    textInputAction: TextInputAction.next,
                    validator: Validators.email,
                  ),
                  AppTextField(
                    label: 'Пароль',
                    controller: _passwordController,
                    enabled: !isLoading,
                    obscureText: true,
                    textInputAction: TextInputAction.done,
                    validator: Validators.loginPassword,
                    onSubmitted: _submit,
                  ),
                  PrimaryButton(
                    label: 'Увійти',
                    isLoading: isLoading,
                    onPressed: _submit,
                  ),
                  AppTextLink(
                    label: 'Забули пароль?',
                    onTap: _openForgotPassword,
                  ),
                  const Text('— або —', style: AppTextStyles.caption),
                  SecondaryButton(
                    label: 'Зареєструватися',
                    onPressed: isLoading ? null : _openRegister,
                  ),
                ],
              );
            },
          ),
        ),
      ),
    );
  }
}
