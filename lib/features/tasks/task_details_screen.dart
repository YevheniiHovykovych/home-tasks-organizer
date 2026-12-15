import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:image_picker/image_picker.dart';

import '../../core/constants/app_colors.dart';
import '../../core/constants/app_dimens.dart';
import '../../core/theme/app_text_styles.dart';
import '../../core/utils/formatters.dart';
import '../../core/utils/load_status.dart';
import '../../core/utils/photo_picker.dart';
import '../../core/utils/ui_utils.dart';
import '../../core/widgets/widgets.dart';
import '../../data/models/household.dart';
import '../../data/models/task.dart';
import '../../data/repositories/media_repository.dart';
import '../../data/repositories/task_repository.dart';
import '../auth/auth_context.dart';
import '../household/cubit/household_cubit.dart';
import 'bloc/tasks_bloc.dart';
import 'bloc/tasks_event.dart';
import 'bloc/tasks_state.dart';
import 'bloc/update_task_bloc.dart';
import 'task_effects.dart';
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
        builder: (_) => BlocProvider(
          create: (context) => UpdateTaskBloc(
            context.read<TaskRepository>(),
            context.read<MediaRepository>(),
          ),
          child: TaskDetailsScreen(taskId: taskId),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final household = context.watch<HouseholdCubit>().state.household;

    return Scaffold(
      appBar: const AppTopBar(title: 'Деталі завдання', showBack: true),
      body: BlocListener<UpdateTaskBloc, UpdateTaskState>(
        listener: (context, state) {
          if (state is TaskUpdateSuccessState) {
            TaskEffects.photoAttached(context, state.task);
          } else if (state is TaskUpdateErrorState) {
            showAppError(context, state.message);
          }
        },
        child: BlocConsumer<TasksBloc, TasksState>(
          // Завдання видалено (нами чи іншим учасником) — повертаємося.
          listenWhen: (previous, current) =>
              current.status == LoadStatus.ready &&
              previous.taskById(taskId) != null &&
              current.taskById(taskId) == null,
          listener: (context, state) {
            final route = ModalRoute.of(context);
            if (route != null && route.isCurrent) Navigator.of(context).pop();
          },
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
          if (task.statusChangedAt case final changedAt?)
            _InfoLine('Статус змінено', formatDateTime(changedAt)),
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
          _PhotoSection(
            task: task,
            householdId: household?.id,
            canAttach: canManage || task.assigneeId == userId,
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

/// Фото-підтвердження виконання: перегляд і додавання з галереї чи камери.
class _PhotoSection extends StatelessWidget {
  const _PhotoSection({
    required this.task,
    required this.householdId,
    required this.canAttach,
  });

  final Task task;
  final String? householdId;
  final bool canAttach;

  Future<void> _attach(BuildContext context, ImageSource source) async {
    final id = householdId;
    if (id == null) return;
    final bloc = context.read<UpdateTaskBloc>();
    try {
      final photo = await pickPhoto(source);
      if (photo == null || bloc.isClosed) return;
      bloc.add(TaskPhotoSubmitted(householdId: id, task: task, photo: photo));
    } on PlatformException {
      if (context.mounted) {
        showAppError(context, 'Не вдалося відкрити галерею чи камеру');
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final isUploading =
        context.watch<UpdateTaskBloc>().state is TaskUpdatingState;
    final photoUrl = task.photoUrl;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: AppSpacing.s,
      children: [
        const Text('Фото виконання', style: AppTextStyles.subtitle),
        if (photoUrl == null)
          const Text('Фото ще не додано', style: AppTextStyles.bodyMuted)
        else
          ClipRRect(
            borderRadius: BorderRadius.circular(12),
            child: Image.network(
              photoUrl,
              height: 220,
              fit: BoxFit.cover,
              loadingBuilder: (context, image, progress) {
                if (progress == null) return image;
                return const SizedBox(
                  height: 220,
                  child: Center(child: CircularProgressIndicator()),
                );
              },
              errorBuilder: (context, error, stackTrace) => const Text(
                'Не вдалося завантажити фото',
                style: AppTextStyles.bodyMuted,
              ),
            ),
          ),
        if (isUploading)
          const LinearProgressIndicator()
        else if (canAttach)
          Row(
            spacing: AppSpacing.m,
            children: [
              Expanded(
                child: SecondaryButton(
                  label: 'З галереї',
                  onPressed: () => _attach(context, ImageSource.gallery),
                ),
              ),
              Expanded(
                child: SecondaryButton(
                  label: 'Камера',
                  onPressed: () => _attach(context, ImageSource.camera),
                ),
              ),
            ],
          ),
      ],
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
