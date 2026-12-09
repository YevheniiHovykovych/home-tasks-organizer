import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../core/constants/app_colors.dart';
import '../../core/widgets/widgets.dart';
import '../../data/services/analytics_service.dart';
import '../home/home_screen.dart';
import '../household/cubit/household_cubit.dart';
import '../household/household_screen.dart';
import '../profile/profile_screen.dart';
import '../tasks/task_form_screen.dart';
import '../tasks/task_list_screen.dart';

/// Оболонка з нижньою навігацією: Головна, Завдання, Дім, Профіль.
///
/// [IndexedStack] зберігає стан вкладок під час перемикання. Номер вкладки —
/// приклад ефемерного стану: він потрібен лише цьому віджету.
class MainShell extends StatefulWidget {
  const MainShell({super.key, this.initialIndex = 0});

  /// Вкладка, яка відкривається першою (0 — Головна ... 3 — Профіль).
  final int initialIndex;

  @override
  State<MainShell> createState() => _MainShellState();
}

class _MainShellState extends State<MainShell> {
  /// Назви екранів вкладок для Firebase Analytics (подія screen_view).
  static const _tabNames = ['home', 'task_list', 'household', 'profile'];

  late int _index;

  @override
  void initState() {
    super.initState();
    _index = widget.initialIndex;
    AnalyticsService.instance.logScreen(_tabNames[_index]);
  }

  /// Перемикає вкладку й повідомляє аналітику про перегляд екрана.
  void _selectTab(int index) {
    setState(() => _index = index);
    AnalyticsService.instance.logScreen(_tabNames[index]);
  }

  @override
  Widget build(BuildContext context) {
    // Без домогосподарства завдання нема кому призначати.
    final hasHousehold = context.select<HouseholdCubit, bool>(
      (cubit) => cubit.state.hasHousehold,
    );

    return Scaffold(
      // Клавіатуру обробляють вкладені Scaffold окремих екранів.
      resizeToAvoidBottomInset: false,
      body: IndexedStack(
        index: _index,
        children: [
          HomeScreen(
            onOpenProfile: () => _selectTab(3),
            onOpenHousehold: () => _selectTab(2),
          ),
          const TaskListScreen(),
          const HouseholdScreen(),
          const ProfileScreen(),
        ],
      ),
      // FAB «+» є лише на вкладках «Головна» та «Завдання».
      floatingActionButton: _index <= 1 && hasHousehold
          ? FloatingActionButton(
              onPressed: () => TaskFormScreen.open(context),
              tooltip: 'Додати завдання',
              backgroundColor: AppColors.primary,
              foregroundColor: Colors.white,
              shape: const CircleBorder(),
              child: const Icon(Icons.add, size: 28),
            )
          : null,
      bottomNavigationBar: AppBottomNav(
        currentIndex: _index,
        onTap: _selectTab,
      ),
    );
  }
}
