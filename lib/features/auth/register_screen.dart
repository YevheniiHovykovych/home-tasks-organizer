import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../core/constants/app_dimens.dart';
import '../../core/theme/app_text_styles.dart';
import '../../core/utils/validators.dart';
import '../../core/widgets/widgets.dart';
import 'bloc/auth_bloc.dart';
import 'bloc/auth_event.dart';

/// Екран «Реєстрація» (макет 01_registration): форма з перевіркою полів.
/// Обліковий запис створює [AuthBloc].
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

  @override
  void dispose() {
    _nameController.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    _confirmController.dispose();
    super.dispose();
  }

  void _submit() {
    if (!_formKey.currentState!.validate()) return;
    FocusScope.of(context).unfocus();
    context.read<AuthBloc>().add(
      AuthRegisterRequested(
        name: _nameController.text,
        email: _emailController.text,
        password: _passwordController.text,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isLoading = context.select<AuthBloc, bool>(
      (bloc) => bloc.state.isSubmitting,
    );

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
                enabled: !isLoading,
                textInputAction: TextInputAction.next,
                validator: Validators.name,
              ),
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
                textInputAction: TextInputAction.next,
                validator: Validators.password,
              ),
              AppTextField(
                label: 'Підтвердження пароля',
                controller: _confirmController,
                enabled: !isLoading,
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
                isLoading: isLoading,
                onPressed: _submit,
              ),
              AppTextLink(
                label: 'Вже є акаунт? Увійти',
                onTap: () {
                  if (!isLoading) Navigator.of(context).maybePop();
                },
              ),
            ],
          ),
        ),
      ),
    );
  }
}
