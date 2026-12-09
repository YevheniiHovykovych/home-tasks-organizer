import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../core/constants/app_dimens.dart';
import '../../core/utils/validators.dart';
import '../../core/widgets/widgets.dart';
import '../auth/bloc/auth_bloc.dart';
import '../auth/bloc/auth_event.dart';
import '../auth/bloc/auth_state.dart';

/// Екран «Зміна пароля» (відкривається з профілю).
///
/// Повторну автентифікацію та вихід у разі застарілого сеансу виконує
/// [AuthBloc].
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

  @override
  void dispose() {
    _currentController.dispose();
    _newController.dispose();
    _confirmController.dispose();
    super.dispose();
  }

  void _save() {
    if (!_formKey.currentState!.validate()) return;
    FocusScope.of(context).unfocus();
    context.read<AuthBloc>().add(
      AuthPasswordChangeRequested(
        currentPassword: _currentController.text,
        newPassword: _newController.text,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return BlocConsumer<AuthBloc, AuthState>(
      listenWhen: (previous, current) =>
          current.notice == AuthNotice.passwordChanged,
      listener: (context, state) => Navigator.of(context).pop(),
      builder: (context, state) {
        final isLoading = state.isSubmitting;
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
                    enabled: !isLoading,
                    obscureText: true,
                    textInputAction: TextInputAction.next,
                    validator: Validators.loginPassword,
                  ),
                  AppTextField(
                    label: 'Новий пароль',
                    controller: _newController,
                    enabled: !isLoading,
                    obscureText: true,
                    textInputAction: TextInputAction.next,
                    validator: (value) =>
                        Validators.password(value) ??
                        Validators.differentFrom(
                          value,
                          _currentController.text,
                        ),
                  ),
                  AppTextField(
                    label: 'Підтвердження нового пароля',
                    controller: _confirmController,
                    enabled: !isLoading,
                    obscureText: true,
                    textInputAction: TextInputAction.done,
                    validator: (value) =>
                        Validators.confirmPassword(value, _newController.text),
                    onSubmitted: _save,
                  ),
                  PrimaryButton(
                    label: 'Зберегти пароль',
                    isLoading: isLoading,
                    onPressed: _save,
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}
