import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../core/theme/app_text_styles.dart';
import '../../core/utils/ui_utils.dart';
import '../../core/widgets/widgets.dart';
import '../../data/models/app_settings.dart';
import '../settings/cubit/settings_cubit.dart';

/// Блок «Налаштування» в профілі. Значення зберігаються на пристрої
/// (SharedPreferences) і відновлюються після перезапуску.
class SettingsSection extends StatelessWidget {
  const SettingsSection({super.key});

  Future<void> _pickSort(BuildContext context, TaskSort selected) async {
    final value = await showOptionsSheet<TaskSort>(
      context,
      title: 'Сортувати',
      options: TaskSort.values,
      labelOf: (sort) => sort.label,
      selected: selected,
    );
    if (value != null && context.mounted) {
      await context.read<SettingsCubit>().setTaskSort(value);
    }
  }

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<SettingsCubit, AppSettings>(
      builder: (context, settings) {
        final cubit = context.read<SettingsCubit>();
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Text('Налаштування', style: AppTextStyles.subtitle),
            const SizedBox(height: 8),
            AppPickerField(
              label: 'Сортування списку завдань',
              value: settings.taskSort.label,
              icon: Icons.sort,
              onTap: () => _pickSort(context, settings.taskSort),
            ),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: const Text(
                'Приховувати виконані завдання',
                style: AppTextStyles.member,
              ),
              value: settings.hideCompleted,
              onChanged: cubit.setHideCompleted,
            ),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: const Text(
                'Нагадування про строки',
                style: AppTextStyles.member,
              ),
              value: settings.remindersEnabled,
              onChanged: cubit.setRemindersEnabled,
            ),
          ],
        );
      },
    );
  }
}
