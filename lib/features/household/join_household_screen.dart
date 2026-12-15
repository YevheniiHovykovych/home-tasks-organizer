import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../core/constants/app_dimens.dart';
import '../../core/theme/app_text_styles.dart';
import '../../core/utils/validators.dart';
import '../../core/widgets/widgets.dart';
import 'cubit/household_cubit.dart';

/// Екран «Приєднатися до домогосподарства» за кодом запрошення.
///
/// Код шукається в колекції `invites` хмарної бази даних.
class JoinHouseholdScreen extends StatefulWidget {
  const JoinHouseholdScreen({super.key});

  @override
  State<JoinHouseholdScreen> createState() => _JoinHouseholdScreenState();
}

class _JoinHouseholdScreenState extends State<JoinHouseholdScreen> {
  final _formKey = GlobalKey<FormState>();
  final _codeController = TextEditingController();

  @override
  void dispose() {
    _codeController.dispose();
    super.dispose();
  }

  void _join() {
    if (!_formKey.currentState!.validate()) return;
    context.read<HouseholdCubit>().join(_codeController.text);
  }

  @override
  Widget build(BuildContext context) {
    final isSubmitting = context.select<HouseholdCubit, bool>(
      (cubit) => cubit.state.isSubmitting,
    );

    return BlocListener<HouseholdCubit, HouseholdState>(
      listenWhen: (previous, current) =>
          current.lastAction == HouseholdAction.joined,
      listener: (context, state) => Navigator.of(context).pop(),
      child: Scaffold(
        appBar: const AppTopBar(
          title: 'Приєднатися за кодом',
          showBack: true,
        ),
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
                  'Введіть код, який вам передав адміністратор '
                  'домогосподарства.',
                  style: AppTextStyles.lead,
                ),
                AppTextField(
                  label: 'Код запрошення',
                  hint: 'A7K9-QX2',
                  controller: _codeController,
                  textInputAction: TextInputAction.done,
                  validator: Validators.inviteCode,
                  onSubmitted: _join,
                ),
                PrimaryButton(
                  label: 'Приєднатися',
                  isLoading: isSubmitting,
                  onPressed: _join,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
