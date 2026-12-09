import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/widgets/widgets.dart';
import '../../../data/models/task.dart';
import '../../household/cubit/household_cubit.dart';
import '../task_details_screen.dart';

/// Картка завдання у списках: бере ім'я виконавця зі стану домогосподарства
/// та відкриває деталі.
class TaskTile extends StatelessWidget {
  const TaskTile({super.key, required this.task});

  final Task task;

  @override
  Widget build(BuildContext context) {
    // select: картка перемальовується, лише якщо змінилося саме це ім'я.
    final assigneeName = context.select<HouseholdCubit, String>(
      (cubit) =>
          cubit.state.household?.memberName(task.assigneeId) ??
          'Не призначено',
    );

    return TaskCard(
      task: task,
      assigneeName: assigneeName,
      onTap: () => TaskDetailsScreen.open(context, task.id),
    );
  }
}
