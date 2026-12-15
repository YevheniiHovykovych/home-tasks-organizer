import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../core/constants/app_dimens.dart';
import '../../core/theme/app_text_styles.dart';
import '../../core/utils/validators.dart';
import '../../core/widgets/widgets.dart';
import 'cubit/household_cubit.dart';

/// Екран «Нове домогосподарство»: код запрошення генерується автоматично.
class CreateHouseholdScreen extends StatefulWidget {
  const CreateHouseholdScreen({super.key});

  @override
  State<CreateHouseholdScreen> createState() => _CreateHouseholdScreenState();
}

class _CreateHouseholdScreenState extends State<CreateHouseholdScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();

  @override
  void dispose() {
    _nameController.dispose();
    super.dispose();
  }

  void _create() {
    if (!_formKey.currentState!.validate()) return;
    context.read<HouseholdCubit>().create(_nameController.text);
  }

  @override
  Widget build(BuildContext context) {
    final isSubmitting = context.select<HouseholdCubit, bool>(
      (cubit) => cubit.state.isSubmitting,
    );

    return BlocListener<HouseholdCubit, HouseholdState>(
      listenWhen: (previous, current) =>
          current.lastAction == HouseholdAction.created,
      listener: (context, state) => Navigator.of(context).pop(),
      child: Scaffold(
        appBar: const AppTopBar(
          title: 'Нове домогосподарство',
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
                  'Вкажіть назву. Після створення застосунок згенерує код '
                  'запрошення для інших учасників.',
                  style: AppTextStyles.lead,
                ),
                AppTextField(
                  label: 'Назва домогосподарства',
                  hint: 'Наприклад, Дім Ковальських',
                  controller: _nameController,
                  textInputAction: TextInputAction.done,
                  validator: Validators.householdName,
                  onSubmitted: _create,
                ),
                PrimaryButton(
                  label: 'Створити',
                  isLoading: isSubmitting,
                  onPressed: _create,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
