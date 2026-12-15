import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../core/utils/load_status.dart';
import '../../core/utils/ui_utils.dart';
import '../auth/bloc/auth_bloc.dart';
import '../auth/bloc/auth_state.dart';
import '../household/cubit/household_cubit.dart';
import '../notifications/cubit/notifications_cubit.dart';
import '../profile/cubit/profile_cubit.dart';
import '../tasks/bloc/tasks_bloc.dart';
import '../tasks/bloc/tasks_event.dart';
import '../tasks/bloc/tasks_state.dart';
import '../tasks/task_effects.dart';

/// Пов'язує BLoC-и між собою: самі вони не знають один про одного.
///
/// * вхід чи вихід — підписатися на дані користувача або відписатися;
/// * зміна домогосподарства — стежити за його завданнями;
/// * зміна статусу чи видалення завдання — повідомити учасників;
/// * нові дані — створити нагадування про строки;
/// * зміна імені чи фото в профілі — оновити дані учасника.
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
          listener: _onHouseholdMessage,
        ),
        BlocListener<HouseholdCubit, HouseholdState>(
          listenWhen: (previous, current) =>
              previous.status != current.status ||
              previous.household?.id != current.household?.id,
          listener: _onHouseholdChanged,
        ),
        BlocListener<TasksBloc, TasksState>(
          listenWhen: (previous, current) =>
              current.errorMessage != null || current.lastChange != null,
          listener: _onTaskAction,
        ),
        BlocListener<TasksBloc, TasksState>(
          listenWhen: (previous, current) => previous.tasks != current.tasks,
          listener: (context, state) => _syncReminders(context),
        ),
        BlocListener<NotificationsCubit, NotificationsState>(
          listenWhen: (previous, current) => previous.status != current.status,
          listener: (context, state) => _syncReminders(context),
        ),
        BlocListener<ProfileCubit, ProfileState>(
          listenWhen: (previous, current) =>
              previous.profile?.name != current.profile?.name ||
              previous.profile?.photoUrl != current.profile?.photoUrl,
          listener: (context, state) => _syncMember(context),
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
      profile.watch(user);
      household.watch(user);
      notifications.watch(user.uid);
    } else {
      // Вихід: скасувати всі підписки та прибрати дані з пам'яті.
      profile.clear();
      household.clear();
      tasks.add(const TasksCleared());
      notifications.clear();
    }
  }

  void _onHouseholdMessage(BuildContext context, HouseholdState state) {
    final error = state.errorMessage;
    if (error != null) {
      showAppError(context, error);
      return;
    }
    final message = state.message;
    if (message != null) showAppMessage(context, message);
    if (state.lastAction == HouseholdAction.left) {
      context.read<NotificationsCubit>().deleteAll();
    }
  }

  void _onHouseholdChanged(BuildContext context, HouseholdState state) {
    if (state.status != LoadStatus.ready) return;
    context.read<TasksBloc>().add(TasksWatchRequested(state.household?.id));
    _syncMember(context);
  }

  void _onTaskAction(BuildContext context, TasksState state) {
    final error = state.errorMessage;
    if (error != null) {
      showAppError(context, error);
      return;
    }
    final change = state.lastChange;
    if (change == null) return;
    switch (change.type) {
      case TaskChangeType.statusChanged:
        TaskEffects.statusChanged(context, change.task);
      case TaskChangeType.deleted:
        TaskEffects.deleted(context, change.task);
    }
  }

  void _syncReminders(BuildContext context) {
    context.read<NotificationsCubit>().syncReminders(
      context.read<TasksBloc>().state.tasks,
    );
  }

  void _syncMember(BuildContext context) {
    final profile = context.read<ProfileCubit>().state.profile;
    if (profile == null || profile.name.isEmpty) return;
    context.read<HouseholdCubit>().syncMember(
      name: profile.name,
      photoUrl: profile.photoUrl,
    );
  }
}
