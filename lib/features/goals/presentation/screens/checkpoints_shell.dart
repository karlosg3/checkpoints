import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/widgets/blueprint_background.dart';
import '../../../updates/presentation/providers/update_providers.dart';
import '../../domain/entities/goal_enums.dart';
import '../providers/goals_state_provider.dart';
import '../widgets/create_goal_sheet.dart';
import 'dashboard_screen.dart';
import 'goals_list_screen.dart';
import 'insights_screen.dart';

class CheckpointsShell extends ConsumerStatefulWidget {
  const CheckpointsShell({super.key});

  @override
  ConsumerState<CheckpointsShell> createState() => _CheckpointsShellState();
}

class _CheckpointsShellState extends ConsumerState<CheckpointsShell> {
  int _selectedIndex = 0;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        ref.read(updateProvider.notifier).checkSilentlyOnce();
      }
    });
  }

  void _goToTab(int index) {
    setState(() => _selectedIndex = index);
  }

  void _openMonthlyGoalsList() {
    ref.read(goalsListFilterProvider.notifier).select(GoalsListFilter.monthly);
    _goToTab(1);
  }

  Future<void> _openCreateGoal() async {
    final selectedMonth = ref.read(selectedMonthProvider);
    final listFilter = ref.read(goalsListFilterProvider);
    final initialScope = (_selectedIndex == 1 &&
            listFilter == GoalsListFilter.undated)
        ? GoalScope.undated
        : GoalScope.month;

    await showCreateGoalSheet(
      context: context,
      initialScope: initialScope,
      initialMonth: selectedMonth,
    );
  }

  @override
  Widget build(BuildContext context) {
    final hasUpdate = ref.watch(
      updateProvider.select((s) => s.result?.hasUpdate ?? false),
    );

    final screens = [
      DashboardScreen(onOpenGoalsList: _openMonthlyGoalsList),
      const GoalsListScreen(),
      const InsightsScreen(),
    ];

    return BlueprintBackground(
      child: Scaffold(
        body: IndexedStack(
          index: _selectedIndex,
          children: screens,
        ),
        floatingActionButton: _selectedIndex == 2
            ? null
            : FloatingActionButton.extended(
                onPressed: _openCreateGoal,
                icon: const Icon(Icons.add_rounded),
                label: const Text('Nuevo Checkpoint'),
              ),
        bottomNavigationBar: NavigationBar(
          selectedIndex: _selectedIndex,
          onDestinationSelected: _goToTab,
          destinations: [
            const NavigationDestination(
              icon: Icon(Icons.flag_outlined),
              selectedIcon: Icon(Icons.flag_rounded),
              label: 'Inicio',
            ),
            const NavigationDestination(
              icon: Icon(Icons.checklist_rounded),
              selectedIcon: Icon(Icons.checklist_rounded),
              label: 'Metas',
            ),
            NavigationDestination(
              icon: Badge(
                isLabelVisible: hasUpdate,
                child: const Icon(Icons.insights_outlined),
              ),
              selectedIcon: Badge(
                isLabelVisible: hasUpdate,
                child: const Icon(Icons.insights_rounded),
              ),
              label: 'Logros',
            ),
          ],
        ),
      ),
    );
  }
}
