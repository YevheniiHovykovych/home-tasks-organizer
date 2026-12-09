import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../core/constants/app_dimens.dart';
import '../../core/theme/app_text_styles.dart';
import '../../core/utils/load_status.dart';
import '../../core/utils/ui_utils.dart';
import '../../core/widgets/widgets.dart';
import '../../data/demo_data.dart';
import '../../data/models/app_settings.dart';
import '../../data/models/member.dart';
import '../../data/models/task.dart';
import '../auth/auth_context.dart';
import '../household/cubit/household_cubit.dart';
import '../settings/cubit/settings_cubit.dart';
import 'bloc/task_filter.dart';
import 'bloc/task_query.dart';
import 'bloc/tasks_bloc.dart';
import 'bloc/tasks_event.dart';
import 'bloc/tasks_state.dart';
import 'widgets/task_tile.dart';

/// Варіант вибору у вікні фільтра; `value == null` означає «Усі».
typedef FilterChoice<T> = ({T? value, String label});

/// Екран «Завдання» (макет 06_tasklist): пошук, фільтри за статусом,
/// виконавцем і категорією, сортування та список карток.
class TaskListScreen extends StatefulWidget {
  const TaskListScreen({super.key});

  @override
  State<TaskListScreen> createState() => _TaskListScreenState();
}

class _TaskListScreenState extends State<TaskListScreen> {
  // Ефемерний стан: чи відкрите поле пошуку та текст у ньому.
  final _searchController = TextEditingController();
  bool _isSearching = false;

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  TaskFilter get _filter => context.read<TasksBloc>().state.filter;

  /// Фільтр — стан застосунку, тому він змінюється подією BLoC.
  void _apply(TaskFilter filter) {
    context.read<TasksBloc>().add(TaskFilterChanged(filter));
  }

  void _toggleSearch() {
    setState(() => _isSearching = !_isSearching);
    if (!_isSearching) {
      _searchController.clear();
      _apply(_filter.withQuery(''));
    }
  }

  /// Спільне вікно вибору значення фільтра з пунктом «Усі».
  Future<void> _pickFilter<T>({
    required String title,
    required List<FilterChoice<T>> choices,
    required T? selected,
    required TaskFilter Function(T? value) apply,
  }) async {
    final options = <FilterChoice<T>>[
      (value: null, label: 'Усі'),
      ...choices,
    ];
    FilterChoice<T>? current;
    for (final option in options) {
      if (option.value == selected) current = option;
    }
    final choice = await showOptionsSheet<FilterChoice<T>>(
      context,
      title: title,
      options: options,
      labelOf: (option) => option.label,
      selected: current,
    );
    if (choice != null && mounted) _apply(apply(choice.value));
  }

  Future<void> _pickSort(TaskSort selected) async {
    final value = await showOptionsSheet<TaskSort>(
      context,
      title: 'Сортувати',
      options: TaskSort.values,
      labelOf: (sort) => sort.label,
      selected: selected,
    );
    // Вибір зберігається на пристрої (SharedPreferences).
    if (value != null && mounted) {
      await context.read<SettingsCubit>().setTaskSort(value);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppTopBar(
        title: 'Завдання',
        actions: [
          IconButton(
            tooltip: _isSearching ? 'Закрити пошук' : 'Пошук',
            icon: Icon(_isSearching ? Icons.close : Icons.search),
            onPressed: _toggleSearch,
          ),
        ],
      ),
      body: BlocBuilder<TasksBloc, TasksState>(
        builder: (context, state) {
          return switch (state.status) {
            LoadStatus.initial || LoadStatus.loading => const Center(
              child: CircularProgressIndicator(),
            ),
            LoadStatus.failure => const StateMessage(
              icon: Icons.error_outline,
              text: 'Не вдалося завантажити завдання',
            ),
            LoadStatus.ready => _buildList(context, state),
          };
        },
      ),
    );
  }

  Widget _buildList(BuildContext context, TasksState state) {
    final settings = context.watch<SettingsCubit>().state;
    final members =
        context.watch<HouseholdCubit>().state.household?.members ??
        const <Member>[];
    final filter = state.filter;
    final tasks = queryTasks(
      state.tasks,
      currentUserId: context.currentUserId,
      filter: filter,
      sort: settings.taskSort,
      hideCompleted: settings.hideCompleted,
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (_isSearching)
          Padding(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.l,
              AppSpacing.m,
              AppSpacing.l,
              0,
            ),
            child: AppTextField(
              label: 'Пошук за назвою',
              controller: _searchController,
              onChanged: (text) => _apply(_filter.withQuery(text)),
            ),
          ),
        _buildFilterBar(filter, members),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: AppSpacing.l),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              AppTextLink(
                label: 'Сортувати: ${settings.taskSort.label} ▾',
                onTap: () => _pickSort(settings.taskSort),
              ),
              Text('Знайдено: ${tasks.length}', style: AppTextStyles.caption),
            ],
          ),
        ),
        Expanded(
          child: tasks.isEmpty
              ? const StateMessage(
                  icon: Icons.task_alt,
                  text: 'Завдань за цими умовами немає',
                )
              // builder створює лише ті картки, що видно на екрані.
              : ListView.separated(
                  padding: const EdgeInsets.fromLTRB(
                    AppSpacing.l,
                    AppSpacing.s,
                    AppSpacing.l,
                    AppSpacing.fabSafeBottom,
                  ),
                  itemCount: tasks.length,
                  itemBuilder: (context, index) {
                    final task = tasks[index];
                    return TaskTile(key: ValueKey(task.id), task: task);
                  },
                  separatorBuilder: (context, index) =>
                      const SizedBox(height: AppSpacing.l),
                ),
        ),
      ],
    );
  }

  Widget _buildFilterBar(TaskFilter filter, List<Member> members) {
    final status = filter.status;
    final isOverdue = status == TaskStatus.overdue;
    String assigneeLabel = 'Виконавець';
    for (final member in members) {
      if (member.id == filter.assigneeId) assigneeLabel = member.name;
    }

    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.l,
        AppSpacing.m,
        AppSpacing.l,
        AppSpacing.s,
      ),
      child: Row(
        spacing: AppSpacing.s,
        children: [
          AppChoiceChip(
            label: 'Усі',
            selected: filter.isClear,
            onTap: () => _apply(TaskFilter(query: filter.query)),
          ),
          AppChoiceChip(
            label: 'Мої',
            selected: filter.onlyMine,
            onTap: () => _apply(filter.toggleMine()),
          ),
          AppChoiceChip(
            label: 'Прострочені',
            selected: isOverdue,
            onTap: () => _apply(
              filter.withStatus(isOverdue ? null : TaskStatus.overdue),
            ),
          ),
          AppChoiceChip(
            label: status == null || isOverdue ? 'Статус ▾' : status.label,
            selected: status != null && !isOverdue,
            onTap: () => _pickFilter<TaskStatus>(
              title: 'Статус',
              choices: [
                for (final value in TaskStatus.values)
                  (value: value, label: value.label),
              ],
              selected: filter.status,
              apply: filter.withStatus,
            ),
          ),
          AppChoiceChip(
            label: '$assigneeLabel ▾',
            selected: filter.assigneeId != null,
            onTap: () => _pickFilter<String>(
              title: 'Виконавець',
              choices: [
                for (final member in members)
                  (value: member.id, label: member.name),
              ],
              selected: filter.assigneeId,
              apply: filter.withAssignee,
            ),
          ),
          AppChoiceChip(
            label: '${filter.category ?? 'Категорія'} ▾',
            selected: filter.category != null,
            onTap: () => _pickFilter<String>(
              title: 'Категорія',
              choices: [
                for (final category in DemoData.categories)
                  (value: category, label: category),
              ],
              selected: filter.category,
              apply: filter.withCategory,
            ),
          ),
        ],
      ),
    );
  }
}
