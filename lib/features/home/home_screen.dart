import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../core/constants/app_colors.dart';
import '../../core/constants/app_dimens.dart';
import '../../core/theme/app_text_styles.dart';
import '../../core/utils/load_status.dart';
import '../../core/widgets/widgets.dart';
import '../../data/models/household.dart';
import '../../data/models/task.dart';
import '../auth/auth_context.dart';
import '../household/cubit/household_cubit.dart';
import '../notifications/cubit/notifications_cubit.dart';
import '../notifications/notifications_screen.dart';
import '../settings/cubit/settings_cubit.dart';
import '../tasks/bloc/task_query.dart';
import '../tasks/bloc/tasks_bloc.dart';
import '../tasks/bloc/tasks_event.dart';
import '../tasks/bloc/tasks_state.dart';
import '../tasks/widgets/task_tile.dart';

/// Головний екран (макет 03_home): статистика та найближчі завдання.
class HomeScreen extends StatelessWidget {
  const HomeScreen({
    super.key,
    required this.onOpenProfile,
    required this.onOpenHousehold,
  });

  /// Перехід на вкладку «Профіль» (піктограма в панелі).
  final VoidCallback onOpenProfile;

  /// Перехід на вкладку «Дім», коли домогосподарства ще немає.
  final VoidCallback onOpenHousehold;

  @override
  Widget build(BuildContext context) {
    final householdState = context.watch<HouseholdCubit>().state;
    final household = householdState.household;

    return Scaffold(
      appBar: AppTopBar(
        title: household?.name ?? 'Головна',
        actions: [
          const _NotificationsButton(),
          IconButton(
            tooltip: 'Профіль',
            icon: const Icon(Icons.person),
            onPressed: onOpenProfile,
          ),
        ],
      ),
      body: BlocBuilder<TasksBloc, TasksState>(
        builder: (context, state) {
          if (state.status == LoadStatus.failure ||
              householdState.status == LoadStatus.failure) {
            return const StateMessage(
              icon: Icons.error_outline,
              text: 'Не вдалося завантажити дані',
            );
          }
          if (state.status != LoadStatus.ready ||
              householdState.status != LoadStatus.ready) {
            return const Center(child: CircularProgressIndicator());
          }
          if (household == null) {
            return StateMessage(
              icon: Icons.home_outlined,
              text:
                  'Створіть домогосподарство або приєднайтеся до наявного, '
                  'щоб додавати завдання',
              actionLabel: 'Перейти на вкладку «Дім»',
              onAction: onOpenHousehold,
            );
          }
          return _Dashboard(state: state, household: household);
        },
      ),
    );
  }
}

/// Вміст головного екрана на сліверах: сітка статистики та список
/// найближчих завдань прокручуються як одне ціле.
class _Dashboard extends StatelessWidget {
  const _Dashboard({required this.state, required this.household});

  final TasksState state;
  final Household household;

  /// Приклади завдань, розподілені між учасниками домогосподарства.
  void _addDemoTasks(BuildContext context) {
    context.read<TasksBloc>().add(
      TasksDemoRequested(
        userId: context.currentUserId,
        memberIds: [for (final member in household.members) member.id],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final nearest = queryTasks(
      state.tasks,
      currentUserId: context.currentUserId,
      hideCompleted: true,
    ).take(5).toList();

    return CustomScrollView(
      slivers: [
        SliverPadding(
          padding: AppSpacing.screen,
          sliver: SliverGrid.count(
            crossAxisCount: 3,
            crossAxisSpacing: AppSpacing.s,
            childAspectRatio: 1.6,
            children: [
              StatTile(
                value: state.activeCount,
                label: 'Активні',
                color: AppColors.blue,
              ),
              StatTile(
                value: state.countByStatus(TaskStatus.done),
                label: 'Виконано',
                color: AppColors.green,
              ),
              StatTile(
                value: state.countByStatus(TaskStatus.overdue),
                label: 'Прострочено',
                color: AppColors.red,
              ),
            ],
          ),
        ),
        const SliverToBoxAdapter(
          child: Padding(
            padding: EdgeInsets.fromLTRB(
              AppSpacing.l,
              0,
              AppSpacing.l,
              AppSpacing.l,
            ),
            child: Text('Найближчі завдання', style: AppTextStyles.subtitle),
          ),
        ),
        if (nearest.isEmpty)
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: AppSpacing.l),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                spacing: AppSpacing.m,
                children: [
                  const Text(
                    'Активних завдань немає',
                    style: AppTextStyles.bodyMuted,
                  ),
                  if (state.tasks.isEmpty)
                    SecondaryButton(
                      label: 'Додати приклади завдань',
                      onPressed: () => _addDemoTasks(context),
                    ),
                ],
              ),
            ),
          ),
        SliverPadding(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.l,
            0,
            AppSpacing.l,
            AppSpacing.fabSafeBottom,
          ),
          sliver: SliverList.separated(
            itemCount: nearest.length,
            itemBuilder: (context, index) => TaskTile(task: nearest[index]),
            separatorBuilder: (context, index) =>
                const SizedBox(height: AppSpacing.l),
          ),
        ),
      ],
    );
  }
}

/// Піктограма сповіщень із лічильником непрочитаних.
class _NotificationsButton extends StatelessWidget {
  const _NotificationsButton();

  @override
  Widget build(BuildContext context) {
    final remindersEnabled = context.select<SettingsCubit, bool>(
      (cubit) => cubit.state.remindersEnabled,
    );
    final unread = context.select<NotificationsCubit, int>(
      (cubit) =>
          cubit.state.unreadCount(remindersEnabled: remindersEnabled),
    );

    return IconButton(
      tooltip: 'Сповіщення',
      onPressed: () => NotificationsScreen.open(context),
      icon: Badge(
        isLabelVisible: unread > 0,
        label: Text('$unread'),
        child: const Icon(Icons.notifications_none),
      ),
    );
  }
}
