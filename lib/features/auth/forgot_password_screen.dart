import 'package:flutter/material.dart';

import '../../core/constants/app_dimens.dart';
import '../../core/theme/app_text_styles.dart';
import '../../core/utils/ui_utils.dart';
import '../../core/utils/validators.dart';
import '../../core/widgets/widgets.dart';
import '../../data/repositories/auth_failure.dart';
import '../../data/repositories/auth_repository.dart';

/// Екран «Відновлення пароля»: Firebase надсилає на пошту лист
/// із посиланням для встановлення нового пароля (п. 3.1 лабораторної №3).
class ForgotPasswordScreen extends StatefulWidget {
  const ForgotPasswordScreen({super.key});

  @override
  State<ForgotPasswordScreen> createState() => _ForgotPasswordScreenState();
}

class _ForgotPasswordScreenState extends State<ForgotPasswordScreen> {
  final _formKey = GlobalKey<FormState>();
  final _emailController = TextEditingController();
  bool _isLoading = false;

  @override
  void dispose() {
    _emailController.dispose();
    super.dispose();
  }

  Future<void> _send() async {
    if (_isLoading) return;
    if (!_formKey.currentState!.validate()) return;

    FocusScope.of(context).unfocus();
    setState(() => _isLoading = true);
    try {
      await AuthRepository.instance.sendPasswordResetEmail(
        email: _emailController.text,
      );
      if (!mounted) return;
      // Firebase не розкриває, чи існує акаунт із такою поштою, тому
      // формулювання умовне.
      showAppMessage(
        context,
        'Якщо акаунт із такою поштою існує, на неї надіслано лист '
        'із посиланням для відновлення пароля',
      );
      Navigator.of(context).pop();
    } on AuthFailure catch (error) {
      if (!mounted) return;
      setState(() => _isLoading = false);
      showAppError(context, error.message);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: const AppTopBar(title: 'Відновлення пароля', showBack: true),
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
                'Вкажіть електронну пошту — ми надішлемо посилання '
                'для встановлення нового пароля.',
                style: AppTextStyles.lead,
              ),
              AppTextField(
                label: 'Електронна пошта',
                controller: _emailController,
                enabled: !_isLoading,
                keyboardType: TextInputType.emailAddress,
                textInputAction: TextInputAction.done,
                validator: Validators.email,
                onSubmitted: _send,
              ),
              PrimaryButton(
                label: 'Надіслати посилання',
                isLoading: _isLoading,
                onPressed: _send,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
