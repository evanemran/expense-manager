import 'package:flutter/material.dart';

import '../../theme/app_colors.dart';
import '../../widgets/bottom_nav.dart';
import '../budget/budget_screen.dart';
import '../home/expense_sheets.dart';
import '../home/home_screen.dart';
import '../insights/insights_screen.dart';
import '../more/more_screen.dart';

class AppShell extends StatefulWidget {
  const AppShell({super.key});

  @override
  State<AppShell> createState() => _AppShellState();
}

class _AppShellState extends State<AppShell> {
  int _index = 0;
  final _moreKey = GlobalKey<NavigatorState>();

  void _select(int index) {
    if (index == 3 && _index == 3) {
      _moreKey.currentState?.popUntil((route) => route.isFirst);
    }
    setState(() => _index = index);
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: _index != 3 || !(_moreKey.currentState?.canPop() ?? false),
      onPopInvokedWithResult: (didPop, _) {
        if (didPop) return;
        if (_moreKey.currentState?.canPop() ?? false) {
          _moreKey.currentState?.pop();
        }
      },
      child: Scaffold(
        backgroundColor: AppColors.cream,
        body: IndexedStack(
          index: _index,
          children: [
            const HomeScreen(),
            const InsightsScreen(),
            const BudgetScreen(),
            Navigator(
              key: _moreKey,
              onGenerateRoute: (settings) {
                return MaterialPageRoute<void>(
                  builder: (_) => const MoreScreen(),
                );
              },
            ),
          ],
        ),
        bottomNavigationBar: AppBottomBar(
          index: _index,
          onSelect: _select,
          onAdd: () => showAddExpenseSheet(context),
        ),
      ),
    );
  }
}
