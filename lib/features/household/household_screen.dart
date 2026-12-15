import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../core/constants/app_colors.dart';
import '../../core/constants/app_dimens.dart';
import '../../core/theme/app_text_styles.dart';
import '../../core/utils/load_status.dart';
import '../../core/utils/ui_utils.dart';
import '../../core/widgets/widgets.dart';
import '../../data/models/household.dart';
import '../../data/models/member.dart';
import '../tasks/bloc/tasks_bloc.dart';
import 'create_household_screen.dart';
import 'cubit/household_cubit.dart';
import 'household_edit_screen.dart';
import 'join_household_screen.dart';
import 'member_details_screen.dart';

/// Екран «Домогосподарство» (макет 08_household).
///
/// Якщо домогосподарство є — код запрошення та список учасників, інакше —
/// пропозиція створити його або приєднатися за кодом.
class HouseholdScreen extends StatelessWidget {
  const HouseholdScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<HouseholdCubit, HouseholdState>(
      builder: (context, state) {
        final household = state.household;
        return Scaffold(
          appBar: AppTopBar(
            title: 'Домогосподарство',
            actions: [
              if (household != null)
                IconButton(
                  tooltip: 'Налаштування домогосподарства',
                  icon: const Icon(Icons.edit_outlined),
                  onPressed: () => HouseholdEditScreen.open(context),
                ),
            ],
          ),
          body: switch (state.status) {
            LoadStatus.initial || LoadStatus.loading => const Center(
              child: CircularProgressIndicator(),
            ),
            LoadStatus.failure => const StateMessage(
              icon: Icons.error_outline,
              text: 'Не вдалося завантажити домогосподарство',
            ),
            LoadStatus.ready =>
              household == null
                  ? const SingleChildScrollView(
                      padding: AppSpacing.screen,
                      child: _NoHousehold(),
                    )
                  : _HouseholdInfo(household: household),
          },
        );
      },
    );
  }
}

/// Стан «домогосподарство є»: код запрошення та учасники (на сліверах).
class _HouseholdInfo extends StatelessWidget {
  const _HouseholdInfo({required this.household});

  final Household household;

  /// «Поділитися»: копіює код запрошення до буфера обміну.
  Future<void> _copyCode(BuildContext context, String message) async {
    await Clipboard.setData(ClipboardData(text: household.inviteCode));
    if (!context.mounted) return;
    showAppMessage(context, message);
  }

  @override
  Widget build(BuildContext context) {
    final members = household.members;

    return CustomScrollView(
      slivers: [
        SliverPadding(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.l,
            AppSpacing.l,
            AppSpacing.l,
            AppSpacing.s,
          ),
          sliver: SliverToBoxAdapter(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              spacing: AppSpacing.l,
              children: [
                Text(household.name, style: AppTextStyles.title),
                _InviteCodeCard(
                  code: household.inviteCode,
                  onShare: () =>
                      _copyCode(context, 'Код запрошення скопійовано'),
                ),
                Text(
                  'Учасники (${members.length})',
                  style: AppTextStyles.subtitle,
                ),
              ],
            ),
          ),
        ),
        SliverList.builder(
          itemCount: members.length,
          itemBuilder: (context, index) => _MemberRow(member: members[index]),
        ),
        SliverPadding(
          padding: AppSpacing.screen,
          sliver: SliverToBoxAdapter(
            child: SecondaryButton(
              label: 'Запросити учасника',
              onPressed: () => _copyCode(
                context,
                'Передайте учаснику код ${household.inviteCode} '
                '(скопійовано)',
              ),
            ),
          ),
        ),
      ],
    );
  }
}

/// Рядок учасника; натискання відкриває його сторінку.
class _MemberRow extends StatelessWidget {
  const _MemberRow({required this.member});

  final Member member;

  @override
  Widget build(BuildContext context) {
    final openTasks = context.select<TasksBloc, int>(
      (bloc) => bloc.state.tasks
          .where((task) => task.assigneeId == member.id && !task.isClosed)
          .length,
    );

    return ListTile(
      leading: UserAvatar(
        size: 32,
        imageUrl: member.photoUrl,
        child: Text(
          member.name.isEmpty ? '?' : member.name.substring(0, 1),
          style: AppTextStyles.subtitle,
        ),
      ),
      title: Text(member.displayName, style: AppTextStyles.member),
      subtitle: Text(
        'Незавершених завдань: $openTasks',
        style: AppTextStyles.caption,
      ),
      trailing: const Icon(Icons.chevron_right),
      onTap: () => MemberDetailsScreen.open(context, member.id),
    );
  }
}

/// Стан «домогосподарства ще немає»: створити власне або приєднатися.
class _NoHousehold extends StatelessWidget {
  const _NoHousehold();

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: AppSpacing.l,
      children: [
        const SizedBox(height: AppSpacing.l),
        const Icon(Icons.home_outlined, size: 72, color: AppColors.primary),
        const Text(
          'У вас ще немає домогосподарства',
          textAlign: TextAlign.center,
          style: AppTextStyles.heading,
        ),
        const Text(
          'Створіть власне домогосподарство та запросіть до нього '
          'учасників або приєднайтеся до наявного за кодом запрошення.',
          textAlign: TextAlign.center,
          style: AppTextStyles.bodyMuted,
        ),
        PrimaryButton(
          label: 'Створити домогосподарство',
          onPressed: () => Navigator.of(context).push(
            MaterialPageRoute<void>(
              settings: const RouteSettings(name: 'household_create'),
              builder: (_) => const CreateHouseholdScreen(),
            ),
          ),
        ),
        SecondaryButton(
          label: 'Приєднатися за кодом',
          onPressed: () => Navigator.of(context).push(
            MaterialPageRoute<void>(
              settings: const RouteSettings(name: 'household_join'),
              builder: (_) => const JoinHouseholdScreen(),
            ),
          ),
        ),
      ],
    );
  }
}

/// Картка з кодом запрошення та кнопкою «Поділитися».
class _InviteCodeCard extends StatelessWidget {
  const _InviteCodeCard({required this.code, required this.onShare});

  final String code;
  final VoidCallback onShare;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.primaryLight,
        borderRadius: BorderRadius.circular(12),
        boxShadow: const [
          BoxShadow(
            color: AppColors.shadow,
            offset: Offset(0, 2),
            blurRadius: 5,
          ),
        ],
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        spacing: AppSpacing.m,
        children: [
          Text(
            code,
            style: AppTextStyles.heading.copyWith(color: AppColors.primary),
          ),
          PrimaryButton(label: 'Поділитися', onPressed: onShare),
        ],
      ),
    );
  }
}
