import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../core/constants/app_colors.dart';
import '../../core/constants/app_dimens.dart';
import '../../core/theme/app_text_styles.dart';
import '../../core/utils/formatters.dart';
import '../../core/utils/load_status.dart';
import '../../core/widgets/widgets.dart';
import '../../data/models/app_notification.dart';
import '../settings/cubit/settings_cubit.dart';
import '../tasks/task_details_screen.dart';
import 'cubit/notifications_cubit.dart';

/// Історія сповіщень: відкрити пов'язане завдання, позначити прочитаними,
/// видалити змахуванням ліворуч.
class NotificationsScreen extends StatelessWidget {
  const NotificationsScreen({super.key});

  static Future<void> open(BuildContext context) {
    return Navigator.of(context).push(
      MaterialPageRoute<void>(
        settings: const RouteSettings(name: 'notifications'),
        builder: (_) => const NotificationsScreen(),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final remindersEnabled = context.select<SettingsCubit, bool>(
      (cubit) => cubit.state.remindersEnabled,
    );

    return Scaffold(
      appBar: AppTopBar(
        title: 'Сповіщення',
        showBack: true,
        actions: [
          IconButton(
            tooltip: 'Позначити всі прочитаними',
            icon: const Icon(Icons.done_all),
            onPressed: () => context.read<NotificationsCubit>().markAllRead(),
          ),
        ],
      ),
      body: BlocBuilder<NotificationsCubit, NotificationsState>(
        builder: (context, state) {
          if (state.status == LoadStatus.failure) {
            return const StateMessage(
              icon: Icons.error_outline,
              text: 'Не вдалося завантажити сповіщення',
            );
          }
          if (state.status != LoadStatus.ready) {
            return const Center(child: CircularProgressIndicator());
          }
          final items = state.visible(remindersEnabled: remindersEnabled);
          if (items.isEmpty) {
            return const StateMessage(
              icon: Icons.notifications_off_outlined,
              text: 'Сповіщень немає',
            );
          }
          return ListView.separated(
            itemCount: items.length,
            itemBuilder: (context, index) =>
                _NotificationTile(item: items[index]),
            separatorBuilder: (context, index) => const Divider(height: 1),
          );
        },
      ),
    );
  }
}

class _NotificationTile extends StatelessWidget {
  const _NotificationTile({required this.item});

  final AppNotification item;

  IconData get _icon {
    return switch (item.type) {
      NotificationType.deadline => Icons.alarm,
      NotificationType.assigned => Icons.assignment_ind_outlined,
      NotificationType.statusChanged => Icons.published_with_changes,
    };
  }

  void _open(BuildContext context) {
    context.read<NotificationsCubit>().markRead(item.id);
    final taskId = item.taskId;
    if (taskId != null) TaskDetailsScreen.open(context, taskId);
  }

  @override
  Widget build(BuildContext context) {
    // Ключ обов'язковий: Dismissible має впізнавати свій елемент списку.
    return Dismissible(
      key: ValueKey(item.id),
      direction: DismissDirection.endToStart,
      background: Container(
        color: AppColors.error,
        alignment: Alignment.centerRight,
        padding: const EdgeInsets.only(right: AppSpacing.l),
        child: const Icon(Icons.delete, color: Colors.white),
      ),
      onDismissed: (_) => context.read<NotificationsCubit>().delete(item.id),
      child: ListTile(
        leading: Icon(_icon, color: AppColors.primary),
        title: Text(
          item.message,
          style: item.isRead ? AppTextStyles.bodyMuted : AppTextStyles.subtitle,
        ),
        subtitle: Text(
          formatDateTime(item.createdAt),
          style: AppTextStyles.caption,
        ),
        trailing: item.isRead
            ? null
            : const Icon(Icons.circle, size: 10, color: AppColors.primary),
        onTap: () => _open(context),
      ),
    );
  }
}
