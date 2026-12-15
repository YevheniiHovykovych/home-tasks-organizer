import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../core/constants/app_colors.dart';
import '../../core/constants/app_dimens.dart';
import '../../core/theme/app_text_styles.dart';
import '../../core/utils/formatters.dart';
import '../../core/utils/ui_utils.dart';
import '../../core/utils/validators.dart';
import '../../core/widgets/widgets.dart';
import '../auth/auth_context.dart';
import 'cubit/household_cubit.dart';

/// Перегляд і редагування домогосподарства: назву змінює адміністратор,
/// залишити домогосподарство може кожен учасник.
class HouseholdEditScreen extends StatefulWidget {
  const HouseholdEditScreen({super.key});

  static Future<void> open(BuildContext context) {
    return Navigator.of(context).push(
      MaterialPageRoute<void>(
        settings: const RouteSettings(name: 'household_edit'),
        builder: (_) => const HouseholdEditScreen(),
      ),
    );
  }

  @override
  State<HouseholdEditScreen> createState() => _HouseholdEditScreenState();
}

class _HouseholdEditScreenState extends State<HouseholdEditScreen> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _nameController;

  @override
  void initState() {
    super.initState();
    final household = context.read<HouseholdCubit>().state.household;
    _nameController = TextEditingController(text: household?.name);
  }

  @override
  void dispose() {
    _nameController.dispose();
    super.dispose();
  }

  void _rename() {
    if (!_formKey.currentState!.validate()) return;
    FocusScope.of(context).unfocus();
    context.read<HouseholdCubit>().rename(_nameController.text);
  }

  Future<void> _confirmLeave() async {
    final confirmed = await showConfirmDialog(
      context,
      title: 'Залишити домогосподарство?',
      message:
          'Ви втратите доступ до спільних завдань. Якщо ви останній '
          'учасник, домогосподарство буде видалено.',
      confirmLabel: 'Залишити',
    );
    if (!confirmed || !mounted) return;
    await context.read<HouseholdCubit>().leave();
  }

  @override
  Widget build(BuildContext context) {
    final userId = context.currentUserId;

    return BlocConsumer<HouseholdCubit, HouseholdState>(
      // Дію успішно завершено — закриваємо екран.
      listenWhen: (previous, current) =>
          previous.isSubmitting &&
          !current.isSubmitting &&
          current.errorMessage == null,
      listener: (context, state) => Navigator.of(context).pop(),
      // Після виходу з домогосподарства вміст не перемальовуємо.
      buildWhen: (previous, current) => current.household != null,
      builder: (context, state) {
        final household = state.household;
        final isAdmin = household?.isAdmin(userId) ?? false;

        return Scaffold(
          appBar: const AppTopBar(
            title: 'Редагування домогосподарства',
            showBack: true,
          ),
          body: household == null
              ? const StateMessage(
                  icon: Icons.home_outlined,
                  text: 'Домогосподарства немає',
                )
              : SingleChildScrollView(
                  padding: AppSpacing.screen,
                  child: Form(
                    key: _formKey,
                    autovalidateMode: AutovalidateMode.onUserInteraction,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      spacing: AppSpacing.l,
                      children: [
                        AppTextField(
                          label: 'Назва домогосподарства',
                          controller: _nameController,
                          enabled: isAdmin && !state.isSubmitting,
                          validator: Validators.householdName,
                        ),
                        Text(
                          'Код запрошення: ${household.inviteCode}',
                          style: AppTextStyles.body,
                        ),
                        Text(
                          'Створено: ${formatDate(household.createdAt)}',
                          style: AppTextStyles.body,
                        ),
                        Text(
                          'Учасників: ${household.members.length}',
                          style: AppTextStyles.body,
                        ),
                        if (isAdmin)
                          PrimaryButton(
                            label: 'Зберегти назву',
                            isLoading: state.isSubmitting,
                            onPressed: _rename,
                          )
                        else
                          const Text(
                            'Змінювати назву може лише адміністратор',
                            style: AppTextStyles.caption,
                          ),
                        SecondaryButton(
                          label: 'Залишити домогосподарство',
                          color: AppColors.error,
                          onPressed: state.isSubmitting ? null : _confirmLeave,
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
