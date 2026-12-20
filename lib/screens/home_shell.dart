import 'package:flutter/material.dart';

import '../l10n/app_text.dart';
import 'budget_screen.dart';
import 'dashboard_screen.dart';
import 'goals_screen.dart';
import 'reports_screen.dart';
import 'transaction_sheet.dart';
import 'transactions_screen.dart';

/// الهيكل الرئيسي: تنقل سفلي (5 تبويبات) + زر إضافة عائم.
class HomeShell extends StatefulWidget {
  const HomeShell({super.key});

  @override
  State<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends State<HomeShell> {
  int _index = 0;

  void _goToTab(int i) => setState(() => _index = i);

  @override
  Widget build(BuildContext context) {
    final tt = AppText.of(context);
    return Scaffold(
      body: IndexedStack(
        index: _index,
        children: [
          DashboardScreen(onGoToTab: _goToTab),
          const TransactionsScreen(),
          const BudgetScreen(),
          const GoalsScreen(),
          const ReportsScreen(),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => TransactionSheet.open(context),
        icon: const Icon(Icons.add),
        label: Text(tt.t('add_transaction')),
      ),
    );
  }
}
