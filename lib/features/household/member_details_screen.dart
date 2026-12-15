import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../core/constants/app_colors.dart';
import '../../core/constants/app_dimens.dart';
import '../../core/theme/app_text_styles.dart';
import '../../core/utils/ui_utils.dart';
import '../../core/widgets/widgets.dart';
import '../../data/models/member.dart';
import '../auth/auth_context.dart';
import '../tasks/bloc/tasks_bloc.dart';
import '../tasks/widgets/task_tile.dart';
import 'cubit/household_cubit.dart';

/// Сторінка учасника: роль, його завдання; адміністратор може видалити
/// учасника з домогосподарства.
class MemberDetailsScreen extends StatelessWidget {
  const MemberDetailsScreen({super.key, required this.memberId});

  final String memberId;

  static Future<void> open(BuildContext context, String memberId) {
    return Navigator.of(context).push(
      MaterialPageRoute<void>(
        settings: const RouteSettings(name: 'member_details'),
        builder: (_) => MemberDetailsScreen(memberId: memberId),
      ),
    );
  }

  Future<void> _confirmRemove(BuildContext context, Member member) async {
    final confirmed = await showConfirmDialog(
      context,
      title: 'Видалити учасника?',
      message: '${member.name} більше не матиме доступу до домогосподарства.',
      confirmLabel: 'Видалити',
    );
    if (!confirmed || !context.mounted) return;
    context.read<HouseholdCubit>().removeMember(member.id);
    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final household = context.watch<HouseholdCubit>().state.household;
    final member = household?.memberById(memberId);
    final userId = context.currentUserId;
    final tasks =
        context
            .watch<TasksBloc>()
            .state
            .tasks
            .where((task) => task.assigneeId == memberId)
            .toList()
          ..sort((a, b) => a.dueDate.compareTo(b.dueDate));

    return Scaffold(
      appBar: const AppTopBar(title: 'Учасник', showBack: true),
      body: member == null
          ? const StateMessage(
              icon: Icons.person_off,
              text: 'Учасника не знайдено',
            )
          : ListView(
              padding: AppSpacing.screen,
              children: [
                Center(
                  child: UserAvatar(
                    size: 72,
                    imageUrl: member.photoUrl,
                    child: Text(
                      member.name.isEmpty ? '?' : member.name.substring(0, 1),
                      style: AppTextStyles.title,
                    ),
                  ),
                ),
                const SizedBox(height: AppSpacing.m),
                Text(
                  member.id == userId ? '${member.name} (це ви)' : member.name,
                  textAlign: TextAlign.center,
                  style: AppTextStyles.heading,
                ),
                Text(
                  member.roleLabel,
                  textAlign: TextAlign.center,
                  style: AppTextStyles.bodyMuted,
                ),
                const SizedBox(height: AppSpacing.l),
                Text(
                  'Завдання учасника (${tasks.length})',
                  style: AppTextStyles.subtitle,
                ),
                for (final task in tasks)
                  Padding(
                    padding: const EdgeInsets.only(top: AppSpacing.m),
                    child: TaskTile(task: task),
                  ),
                if ((household?.isAdmin(userId) ?? false) &&
                    member.id != userId)
                  Padding(
                    padding: const EdgeInsets.only(top: AppSpacing.l),
                    child: SecondaryButton(
                      label: 'Видалити з домогосподарства',
                      color: AppColors.error,
                      onPressed: () => _confirmRemove(context, member),
                    ),
                  ),
              ],
            ),
    );
  }
}
