import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../core/constants/app_dimens.dart';
import '../../core/utils/formatters.dart';
import '../../core/utils/ui_utils.dart';
import '../../core/utils/validators.dart';
import '../../core/widgets/widgets.dart';
import '../../data/demo_data.dart';
import '../../data/models/member.dart';
import '../../data/models/task.dart';
import '../../data/repositories/media_repository.dart';
import '../../data/repositories/task_repository.dart';
import '../auth/auth_context.dart';
import '../household/cubit/household_cubit.dart';
import 'bloc/create_task_bloc.dart';
import 'bloc/update_task_bloc.dart';
import 'task_effects.dart';

/// Екран «Нове завдання» (макет 04_taskform). Якщо передано [task],
/// працює в режимі редагування.
///
/// Чернетка (значення полів до натискання «Зберегти») — локальний стан
/// віджета; готовий об'єкт передається подією в [CreateTaskBloc] або
/// [UpdateTaskBloc].
class TaskFormScreen extends StatefulWidget {
  const TaskFormScreen({super.key, this.task});

  final Task? task;

  static Future<void> open(BuildContext context, {Task? task}) {
    return Navigator.of(context).push(
      MaterialPageRoute<void>(
        settings: const RouteSettings(name: 'task_form'),
        // BLoC-и живуть стільки, скільки відкрита форма.
        builder: (_) => MultiBlocProvider(
          providers: [
            BlocProvider(
              create: (context) =>
                  CreateTaskBloc(context.read<TaskRepository>()),
            ),
            BlocProvider(
              create: (context) => UpdateTaskBloc(
                context.read<TaskRepository>(),
                context.read<MediaRepository>(),
              ),
            ),
          ],
          child: TaskFormScreen(task: task),
        ),
      ),
    );
  }

  @override
  State<TaskFormScreen> createState() => _TaskFormScreenState();
}

class _TaskFormScreenState extends State<TaskFormScreen> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _titleController;
  late final TextEditingController _descriptionController;
  String? _category;
  String? _assigneeId;
  DateTime? _dueDate;
  late TaskPriority _priority;
  late TaskRepeat _repeat;

  bool get _isEditing => widget.task != null;

  @override
  void initState() {
    super.initState();
    final task = widget.task;
    _titleController = TextEditingController(text: task?.title);
    _descriptionController = TextEditingController(text: task?.description);
    _category = task?.category;
    _assigneeId = task?.assigneeId;
    _dueDate = task?.dueDate;
    _priority = task?.priority ?? TaskPriority.medium;
    _repeat = task?.repeat ?? TaskRepeat.none;
  }

  @override
  void dispose() {
    _titleController.dispose();
    _descriptionController.dispose();
    super.dispose();
  }

  Member? _findAssignee(List<Member> members) {
    for (final member in members) {
      if (member.id == _assigneeId) return member;
    }
    return null;
  }

  Future<void> _pickCategory() async {
    final value = await showOptionsSheet<String>(
      context,
      title: 'Категорія',
      options: DemoData.categories,
      labelOf: (category) => category,
      selected: _category,
    );
    if (value != null && mounted) setState(() => _category = value);
  }

  Future<void> _pickAssignee(List<Member> members) async {
    final value = await showOptionsSheet<Member>(
      context,
      title: 'Виконавець',
      options: members,
      labelOf: (member) => member.name,
      selected: _findAssignee(members),
    );
    if (value != null && mounted) setState(() => _assigneeId = value.id);
  }

  Future<void> _pickRepeat() async {
    final value = await showOptionsSheet<TaskRepeat>(
      context,
      title: 'Повторювати завдання',
      options: TaskRepeat.values,
      labelOf: (repeat) => repeat.label,
      selected: _repeat,
    );
    if (value != null && mounted) setState(() => _repeat = value);
  }

  /// Вибір дати та часу виконання системними діалогами.
  Future<void> _pickDeadline() async {
    final current = _dueDate;
    final date = await showDatePicker(
      context: context,
      initialDate: current ?? DateTime.now(),
      firstDate: DateTime(2020),
      lastDate: DateTime(2100),
    );
    if (date == null || !mounted) return;

    final time = await showTimePicker(
      context: context,
      initialTime: current == null
          ? const TimeOfDay(hour: 19, minute: 0)
          : TimeOfDay.fromDateTime(current),
    );
    if (time == null || !mounted) return;

    setState(() {
      _dueDate = DateTime(
        date.year,
        date.month,
        date.day,
        time.hour,
        time.minute,
      );
    });
  }

  void _save() {
    if (!_formKey.currentState!.validate()) return;

    final category = _category;
    final assigneeId = _assigneeId;
    final dueDate = _dueDate;
    if (category == null || assigneeId == null || dueDate == null) {
      showAppError(context, 'Оберіть категорію, виконавця та строк виконання');
      return;
    }

    final original = widget.task;
    if (original == null && dueDate.isBefore(DateTime.now())) {
      showAppError(context, 'Строк виконання має бути в майбутньому');
      return;
    }

    final householdId = context.read<HouseholdCubit>().state.household?.id;
    if (householdId == null) {
      showAppError(context, 'Спочатку створіть домогосподарство');
      return;
    }

    final title = _titleController.text.trim();
    final description = _descriptionController.text.trim();
    if (original == null) {
      context.read<CreateTaskBloc>().add(
        CreateTaskSubmitted(
          householdId: householdId,
          task: Task(
            id: '', // ідентифікатор присвоїть репозиторій
            title: title,
            description: description,
            category: category,
            assigneeId: assigneeId,
            authorId: context.currentUserId,
            createdAt: DateTime.now(),
            dueDate: dueDate,
            priority: _priority,
            repeat: _repeat,
          ),
        ),
      );
    } else {
      context.read<UpdateTaskBloc>().add(
        UpdateTaskSubmitted(
          householdId: householdId,
          previous: original,
          task: original.copyWith(
            title: title,
            description: description,
            category: category,
            assigneeId: assigneeId,
            dueDate: dueDate,
            priority: _priority,
            repeat: _repeat,
          ),
        ),
      );
    }
  }

  /// Реакція на результат створення.
  void _onCreateState(BuildContext context, CreateTaskState state) {
    if (state is TaskCreateSuccessState) {
      TaskEffects.created(context, state.task);
      Navigator.of(context).pop();
    } else if (state is TaskCreateErrorState) {
      showAppError(context, state.message);
    }
  }

  /// Реакція на результат редагування.
  void _onUpdateState(BuildContext context, UpdateTaskState state) {
    if (state is TaskUpdateSuccessState) {
      final previous = state.previous;
      if (previous != null) {
        TaskEffects.updated(context, state.task, previous);
      }
      Navigator.of(context).pop();
    } else if (state is TaskUpdateErrorState) {
      showAppError(context, state.message);
    }
  }

  @override
  Widget build(BuildContext context) {
    final dueDate = _dueDate;
    final members =
        context.watch<HouseholdCubit>().state.household?.members ??
        const <Member>[];
    // Поки триває запис, кнопка показує індикатор і не натискається.
    final isSaving =
        context.watch<CreateTaskBloc>().state is TaskCreatingState ||
        context.watch<UpdateTaskBloc>().state is TaskUpdatingState;

    final form = Scaffold(
      appBar: AppTopBar(
        title: _isEditing ? 'Редагування завдання' : 'Нове завдання',
        leading: IconButton(
          tooltip: 'Закрити',
          icon: const Icon(Icons.close),
          onPressed: () => Navigator.of(context).maybePop(),
        ),
      ),
      body: SingleChildScrollView(
        padding: AppSpacing.screen,
        child: Form(
          key: _formKey,
          autovalidateMode: AutovalidateMode.onUserInteraction,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: AppSpacing.l,
            children: [
              AppTextField(
                label: 'Назва завдання',
                controller: _titleController,
                textInputAction: TextInputAction.next,
                validator: Validators.taskTitle,
              ),
              AppTextField(
                label: 'Опис',
                controller: _descriptionController,
                keyboardType: TextInputType.multiline,
                maxLines: 3,
                validator: Validators.taskDescription,
              ),
              AppPickerField(
                label: 'Категорія',
                value: _category,
                placeholder: 'Оберіть категорію',
                onTap: _pickCategory,
              ),
              AppPickerField(
                label: 'Виконавець',
                value: _findAssignee(members)?.name,
                placeholder: 'Оберіть виконавця',
                onTap: () => _pickAssignee(members),
              ),
              AppPickerField(
                label: 'Строк виконання',
                value: dueDate == null ? null : formatDateTime(dueDate),
                placeholder: 'Оберіть дату й час',
                onTap: _pickDeadline,
              ),
              Row(
                spacing: AppSpacing.s,
                children: [
                  for (final priority in TaskPriority.values)
                    AppChoiceChip(
                      label: priority.label,
                      selected: priority == _priority,
                      onTap: () => setState(() => _priority = priority),
                    ),
                ],
              ),
              AppPickerField(
                label: 'Повторювати завдання',
                value: _repeat.label,
                icon: Icons.repeat,
                onTap: _pickRepeat,
              ),
              PrimaryButton(
                label: 'Зберегти',
                isLoading: isSaving,
                onPressed: _save,
              ),
            ],
          ),
        ),
      ),
    );

    return MultiBlocListener(
      listeners: [
        BlocListener<CreateTaskBloc, CreateTaskState>(listener: _onCreateState),
        BlocListener<UpdateTaskBloc, UpdateTaskState>(listener: _onUpdateState),
      ],
      child: form,
    );
  }
}
