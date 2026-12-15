import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../core/utils/ui_utils.dart';
import '../../data/models/app_notification.dart';
import '../../data/models/task.dart';
import '../../data/services/analytics_service.dart';
import '../auth/auth_context.dart';
import '../household/cubit/household_cubit.dart';
import '../notifications/cubit/notifications_cubit.dart';

/// Дії після успішної зміни завдання, спільні для кількох екранів:
/// повідомлення користувачу, сповіщення іншим учасникам та аналітика.
class TaskEffects {
  TaskEffects._();

  static void created(BuildContext context, Task task) {
    showAppMessage(context, 'Завдання створено');
    _notify(
      context,
      recipients: {task.assigneeId},
      type: NotificationType.assigned,
      message: 'Вам призначено завдання «${task.title}»',
      taskId: task.id,
    );
    AnalyticsService.instance.logEvent('task_created');
  }

  static void updated(BuildContext context, Task task, Task previous) {
    showAppMessage(context, 'Зміни збережено');
    if (previous.assigneeId != task.assigneeId) {
      _notify(
        context,
        recipients: {task.assigneeId},
        type: NotificationType.assigned,
        message: 'Вам призначено завдання «${task.title}»',
        taskId: task.id,
      );
    } else {
      _notify(
        context,
        recipients: _others(context, task),
        type: NotificationType.statusChanged,
        message: 'Завдання «${task.title}» змінено',
        taskId: task.id,
      );
    }
    AnalyticsService.instance.logEvent('task_updated');
  }

  static void statusChanged(BuildContext context, Task task) {
    showAppMessage(context, 'Статус: ${task.status.label}');
    _notify(
      context,
      recipients: _others(context, task),
      type: NotificationType.statusChanged,
      message: '«${task.title}»: статус змінено на «${task.status.label}»',
      taskId: task.id,
    );
    AnalyticsService.instance.logEvent('task_status_changed');
  }

  static void deleted(BuildContext context, Task task) {
    showAppMessage(context, 'Завдання видалено');
    context.read<NotificationsCubit>().removeForTask(task.id);
    _notify(
      context,
      recipients: _others(context, task),
      type: NotificationType.statusChanged,
      message: 'Завдання «${task.title}» видалено',
    );
    AnalyticsService.instance.logEvent('task_deleted');
  }

  static void photoAttached(BuildContext context, Task task) {
    showAppMessage(context, 'Фото додано до завдання');
    _notify(
      context,
      recipients: _others(context, task),
      type: NotificationType.statusChanged,
      message: 'До завдання «${task.title}» додано фото',
      taskId: task.id,
    );
    AnalyticsService.instance.logEvent('task_photo_attached');
  }

  /// Автор і виконавець, крім того, хто виконав дію.
  static Set<String> _others(BuildContext context, Task task) {
    return {task.authorId, task.assigneeId}..remove(context.currentUserId);
  }

  static void _notify(
    BuildContext context, {
    required Set<String> recipients,
    required NotificationType type,
    required String message,
    String? taskId,
  }) {
    final household = context.read<HouseholdCubit>().state.household;
    if (household == null) return;
    context.read<NotificationsCubit>().notify(
      // Лише ті, хто досі є учасником домогосподарства.
      recipients: recipients.where((id) => household.memberById(id) != null),
      type: type,
      message: message,
      taskId: taskId,
      householdId: household.id,
    );
  }
}
