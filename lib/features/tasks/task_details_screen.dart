import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../core/constants/app_colors.dart';
import '../../core/constants/app_dimens.dart';
import '../../core/theme/app_text_styles.dart';
import '../../core/utils/formatters.dart';
import '../../core/utils/ui_utils.dart';
import '../../core/widgets/widgets.dart';
import '../../data/models/household.dart';
import '../../data/models/task.dart';
import '../auth/auth_context.dart';
import '../household/cubit/household_cubit.dart';
import 'bloc/tasks_bloc.dart';
import 'bloc/tasks_event.dart';
import 'bloc/tasks_state.dart';
import 'task_form_screen.dart';

/// Екран «Деталі завдання» (макет 05_taskdetails): перегляд, зміна
/// статусу, перехід до редагування та видалення.
///
/// Отримує лише ідентифікатор, а саме завдання бере зі стану [TasksBloc],
/// тому після редагування показує нові дані без передавання параметрів.
class TaskDetailsScreen extends StatelessWidget {
  const TaskDetailsScreen({super.key, required this.taskId});

  final String taskId;

  /// Відкриває екран деталей поверх поточного.
  static Future<void> open(BuildContext context, String taskId) {
    return Navigator.of(context).push(
      MaterialPageRoute<void>(
        settings: const RouteSettings(name: 'task_details'),
        builder: (_) => TaskDetailsScreen(taskId: taskId),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final household = context.watch<HouseholdCubit>().state.household;

    return Scaffold(
      appBar: const AppTopBar(title: 'Деталі завдання', showBack: true),
      body: BlocConsumer<TasksBloc, TasksState>(
        // Завдання видалено — повертаємося назад.
        listenWhen: (previous, current) =>
            current.lastChange?.type == TaskChangeType.deleted &&
            current.lastChange?.task.id == taskId,
        listener: (context, state) => Navigator.of(context).pop(),
        // Під час закриття екрана залишаємо на ньому попередній вміст.
        buildWhen: (previous, current) => current.taskById(taskId) != null,
        builder: (context, state) {
          final task = state.taskById(taskId);
          if (task == null) {
            return const StateMessage(
              icon: Icons.search_off,
              text: 'Завдання не знайдено',
            );
          }
          return _TaskDetails(task: task, household: household);
        },
      ),
    );
  }
}

class _TaskDetails extends StatelessWidget {
  const _TaskDetails({required this.task, required this.household});

  final Task task;
  final Household? household;

  Future<void> _confirmDelete(BuildContext context) async {
    final confirmed = await showConfirmDialog(
      context,
      title: 'Видалити завдання?',
      message: 'Завдання «${task.title}» буде видалено.',
      confirmLabel: 'Видалити',
    );
    if (!confirmed || !context.mounted) return;
    context.read<TasksBloc>().add(TaskDeleted(task.id));
  }

  @override
  Widget build(BuildContext context) {
    final userId = context.currentUserId;
    // Редагувати й видаляти може автор завдання або адміністратор.
    final canManage =
        task.authorId == userId || (household?.isAdmin(userId) ?? false);

    return SingleChildScrollView(
      padding: AppSpacing.screen,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: AppSpacing.l,
        children: [
          Row(
            spacing: AppSpacing.s,
            children: [
              Expanded(child: Text(task.title, style: AppTextStyles.title)),
              StatusBadge(status: task.effectiveStatus),
            ],
          ),
          if (task.description.isNotEmpty)
            Text(task.description, style: AppTextStyles.bodyMuted),
          _InfoLine('Категорія', task.category),
          _InfoLine(
            'Виконавець',
            household?.memberName(task.assigneeId) ?? 'Не призначено',
          ),
          _InfoLine(
            'Автор',
            household?.memberName(task.authorId) ?? 'Невідомо',
          ),
          _InfoLine('Створено', formatDateTime(task.createdAt)),
          _InfoLine('Строк виконання', task.dueFull),
          _InfoLine('Пріоритет', task.priority.label),
          _InfoLine('Повторення', task.repeat.label),
          if (task.effectiveStatus == TaskStatus.overdue)
            Text(
              'Строк виконання минув — завдання прострочене',
              style: AppTextStyles.body.copyWith(color: AppColors.error),
            ),
          Wrap(
            spacing: 4,
            runSpacing: AppSpacing.s,
            children: [
              for (final status in TaskStatus.selectable)
                AppChoiceChip(
                  label: status.label,
                  selected: status == task.status,
                  onTap: () {
                    if (status == task.status) return;
                    context.read<TasksBloc>().add(
                      TaskStatusChanged(taskId: task.id, status: status),
                    );
                  },
                ),
            ],
          ),
          if (canManage)
            Row(
              spacing: AppSpacing.m,
              children: [
                Expanded(
                  child: SecondaryButton(
                    label: 'Редагувати',
                    onPressed: () => TaskFormScreen.open(context, task: task),
                  ),
                ),
                Expanded(
                  child: SecondaryButton(
                    label: 'Видалити',
                    color: AppColors.error,
                    onPressed: () => _confirmDelete(context),
                  ),
                ),
              ],
            )
          else
            const Text(
              'Редагувати й видаляти може автор або адміністратор',
              style: AppTextStyles.caption,
            ),
        ],
      ),
    );
  }
}

class _InfoLine extends StatelessWidget {
  const _InfoLine(this.label, this.value);

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Text('$label: $value', style: AppTextStyles.body);
  }
}
