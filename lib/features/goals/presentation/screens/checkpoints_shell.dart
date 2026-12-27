import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../updates/presentation/providers/update_providers.dart';
import '../../domain/entities/goal_enums.dart';
import '../providers/goals_state_provider.dart';
import '../widgets/create_goal_sheet.dart';
import 'dashboard_screen.dart';
import 'insights_screen.dart';
import 'monthly_screen.dart';
import 'undated_screen.dart';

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

  Future<void> _openCreateGoal() async {
    final selectedMonth = ref.read(selectedMonthProvider);
    final initialScope = switch (_selectedIndex) {
      1 => GoalScope.month,
      2 => GoalScope.undated,
      _ => GoalScope.month,
    };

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
      DashboardScreen(onNavigateToTab: _goToTab),
      const MonthlyScreen(),
      const UndatedScreen(),
      const InsightsScreen(),
    ];

    return Scaffold(
      body: IndexedStack(
        index: _selectedIndex,
        children: screens,
      ),
      floatingActionButton: _selectedIndex == 3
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
            icon: Icon(Icons.calendar_month_outlined),
            selectedIcon: Icon(Icons.calendar_month_rounded),
            label: 'Meses',
          ),
          const NavigationDestination(
            icon: Icon(Icons.all_inclusive_outlined),
            selectedIcon: Icon(Icons.all_inclusive_rounded),
            label: 'Sin fecha',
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
    );
  }
}
