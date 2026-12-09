import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../core/utils/ui_utils.dart';
import '../../data/models/app_notification.dart';
import '../../data/models/household.dart';
import '../../data/models/task.dart';
import '../../data/services/analytics_service.dart';
import '../auth/auth_context.dart';
import '../auth/bloc/auth_bloc.dart';
import '../auth/bloc/auth_state.dart';
import '../household/cubit/household_cubit.dart';
import '../notifications/cubit/notifications_cubit.dart';
import '../profile/cubit/profile_cubit.dart';
import '../tasks/bloc/tasks_bloc.dart';
import '../tasks/bloc/tasks_event.dart';
import '../tasks/bloc/tasks_state.dart';

/// Пов'язує BLoC-и між собою: самі вони не знають один про одного.
///
/// * вхід чи вихід — завантажити або очистити дані користувача;
/// * зміна домогосподарства — замінити завдання та сповіщення;
/// * зміна завдання — показати повідомлення й додати сповіщення;
/// * зміна імені в профілі — оновити ім'я учасника.
class SessionListener extends StatelessWidget {
  const SessionListener({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return MultiBlocListener(
      listeners: [
        BlocListener<AuthBloc, AuthState>(
          listenWhen: (previous, current) =>
              previous.status != current.status ||
              previous.user?.uid != current.user?.uid,
          listener: _onSessionChanged,
        ),
        BlocListener<HouseholdCubit, HouseholdState>(
          listenWhen: (previous, current) =>
              current.errorMessage != null || current.message != null,
          listener: _onHouseholdChanged,
        ),
        BlocListener<TasksBloc, TasksState>(
          listenWhen: (previous, current) =>
              current.errorMessage != null || current.lastChange != null,
          listener: _onTasksChanged,
        ),
        BlocListener<ProfileCubit, ProfileState>(
          listenWhen: (previous, current) =>
              previous.profile?.name != current.profile?.name,
          listener: (context, state) {
            final profile = state.profile;
            if (profile != null && profile.name.isNotEmpty) {
              context.read<HouseholdCubit>().renameMember(
                profile.uid,
                profile.name,
              );
            }
          },
        ),
      ],
      child: child,
    );
  }

  void _onSessionChanged(BuildContext context, AuthState state) {
    final profile = context.read<ProfileCubit>();
    final household = context.read<HouseholdCubit>();
    final tasks = context.read<TasksBloc>();
    final notifications = context.read<NotificationsCubit>();
    final user = state.user;

    if (state.status == AuthStatus.authenticated && user != null) {
      // Новий користувач починає з порожніми даними, а наявний під час
      // першого запуску отримує демонстраційне домогосподарство.
      final seedDemo = !state.isNewUser;
      profile.load(user);
      household.load(user, seedDemo: seedDemo);
      tasks.add(TasksLoadRequested(userId: user.uid, seedDemo: seedDemo));
      notifications.load(user.uid, seedDemo: seedDemo);
    } else {
      profile.clear();
      household.clear();
      tasks.add(const TasksCleared());
      notifications.clear();
    }
  }

  void _onHouseholdChanged(BuildContext context, HouseholdState state) {
    final error = state.errorMessage;
    if (error != null) {
      showAppError(context, error);
      return;
    }
    final message = state.message;
    if (message != null) showAppMessage(context, message);

    final action = state.lastAction;
    if (action != null) {
      context.read<TasksBloc>().add(
        TasksReseeded(seedDemo: action == HouseholdAction.joined),
      );
      context.read<NotificationsCubit>().reset();
    }
  }

  void _onTasksChanged(BuildContext context, TasksState state) {
    final error = state.errorMessage;
    if (error != null) {
      showAppError(context, error);
      return;
    }
    final change = state.lastChange;
    if (change == null) return;

    final task = change.task;
    final notifications = context.read<NotificationsCubit>();
    final household = context.read<HouseholdCubit>().state.household;
    final userId = context.currentUserId;

    switch (change.type) {
      case TaskChangeType.created:
        showAppMessage(context, 'Завдання створено');
        notifications.add(
          type: NotificationType.assigned,
          message: _assignmentText(task, userId, household),
          taskId: task.id,
        );
        AnalyticsService.instance.logEvent('task_created');
      case TaskChangeType.updated:
        showAppMessage(context, 'Зміни збережено');
        if (change.previous?.assigneeId != task.assigneeId) {
          notifications.add(
            type: NotificationType.assigned,
            message: _assignmentText(task, userId, household),
            taskId: task.id,
          );
        }
        AnalyticsService.instance.logEvent('task_updated');
      case TaskChangeType.statusChanged:
        showAppMessage(context, 'Статус: ${task.status.label}');
        notifications.add(
          type: NotificationType.statusChanged,
          message:
              '«${task.title}»: статус змінено на «${task.status.label}»',
          taskId: task.id,
        );
        AnalyticsService.instance.logEvent('task_status_changed');
      case TaskChangeType.deleted:
        showAppMessage(context, 'Завдання видалено');
        notifications.removeForTask(task.id);
        AnalyticsService.instance.logEvent('task_deleted');
    }
  }

  static String _assignmentText(
    Task task,
    String userId,
    Household? household,
  ) {
    if (task.assigneeId == userId) {
      return 'Вам призначено завдання «${task.title}»';
    }
    final name = household?.memberName(task.assigneeId) ?? 'учаснику';
    return 'Завдання «${task.title}» призначено: $name';
  }
}
