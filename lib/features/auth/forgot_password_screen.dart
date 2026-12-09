import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../core/constants/app_dimens.dart';
import '../../core/theme/app_text_styles.dart';
import '../../core/utils/validators.dart';
import '../../core/widgets/widgets.dart';
import 'bloc/auth_bloc.dart';
import 'bloc/auth_event.dart';
import 'bloc/auth_state.dart';

/// Екран «Відновлення пароля»: Firebase надсилає на пошту лист
/// із посиланням для встановлення нового пароля.
class ForgotPasswordScreen extends StatefulWidget {
  const ForgotPasswordScreen({super.key});

  @override
  State<ForgotPasswordScreen> createState() => _ForgotPasswordScreenState();
}

class _ForgotPasswordScreenState extends State<ForgotPasswordScreen> {
  final _formKey = GlobalKey<FormState>();
  final _emailController = TextEditingController();

  @override
  void dispose() {
    _emailController.dispose();
    super.dispose();
  }

  void _send() {
    if (!_formKey.currentState!.validate()) return;
    FocusScope.of(context).unfocus();
    context.read<AuthBloc>().add(
      AuthPasswordResetRequested(_emailController.text),
    );
  }

  @override
  Widget build(BuildContext context) {
    // Лист надіслано — повертаємося на екран входу.
    return BlocListener<AuthBloc, AuthState>(
      listenWhen: (previous, current) =>
          current.notice == AuthNotice.passwordResetSent,
      listener: (context, state) => Navigator.of(context).pop(),
      child: Scaffold(
        appBar: const AppTopBar(title: 'Відновлення пароля', showBack: true),
        body: SingleChildScrollView(
          padding: AppSpacing.screen,
          child: Form(
            key: _formKey,
            autovalidateMode: AutovalidateMode.onUserInteraction,
            child: BlocBuilder<AuthBloc, AuthState>(
              builder: (context, state) => Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                spacing: AppSpacing.l,
                children: [
                  const Text(
                    'Вкажіть електронну пошту — ми надішлемо посилання '
                    'для встановлення нового пароля.',
                    style: AppTextStyles.lead,
                  ),
                  AppTextField(
                    label: 'Електронна пошта',
                    controller: _emailController,
                    enabled: !state.isSubmitting,
                    keyboardType: TextInputType.emailAddress,
                    textInputAction: TextInputAction.done,
                    validator: Validators.email,
                    onSubmitted: _send,
                  ),
                  PrimaryButton(
                    label: 'Надіслати посилання',
                    isLoading: state.isSubmitting,
                    onPressed: _send,
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
