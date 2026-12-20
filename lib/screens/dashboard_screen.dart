import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../core/app_theme.dart';
import '../core/format.dart';
import '../l10n/app_text.dart';
import '../models/transaction.dart';
import '../providers/app_data.dart';
import '../providers/settings_provider.dart';
import '../widgets/common.dart';
import '../widgets/summary_cards.dart';
import '../widgets/transaction_tile.dart';
import 'recurring_screen.dart';
import 'settings_screen.dart';
import 'transaction_sheet.dart';
import 'accounts_screen.dart';

/// الشاشة الرئيسية: المتبقي أولاً، ثم إجراءات سريعة وميزانية وأهداف وآخر العمليات.
class DashboardScreen extends StatefulWidget {
  final void Function(int tabIndex) onGoToTab;

  const DashboardScreen({super.key, required this.onGoToTab});

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  DateTime _month = DateTime.now();

  @override
  Widget build(BuildContext context) {
    final tt = AppText.of(context);
    final theme = Theme.of(context);
    final data = context.watch<AppData>();
    final settings = context.watch<SettingsProvider>();
    final symbol = settings.currencySymbol;

    if (data.loading) {
      return const Center(child: CircularProgressIndicator());
    }

    final stats = data.statsFor(_month.year, _month.month);
    final monthLabel = Format.monthName(_month.month, ar: tt.isAr);
    final recent = data.transactions.take(5).toList();
    final activeGoals = data.goals.where((g) => !g.isCompleted).toList()
      ..sort((a, b) {
        final ad = a.targetDate, bd = b.targetDate;
        if (ad == null && bd == null) return 0;
        if (ad == null) return 1;
        if (bd == null) return -1;
        return ad.compareTo(bd);
      });
    final topGoals = activeGoals.take(3).toList();

    return Scaffold(
      appBar: AppBar(
        title: Text(tt.t('app_name'),
            style: theme.textTheme.titleLarge
                ?.copyWith(fontWeight: FontWeight.w800)),
        centerTitle: false,
        actions: [
          IconButton(
            tooltip: tt.t('accounts_title'),
            icon: const Icon(Icons.account_balance_wallet_outlined),
            onPressed: () => Navigator.push(
                context,
                MaterialPageRoute(
                    builder: (_) => const AccountsScreen())),
          ),
          IconButton(
            tooltip: tt.t('settings'),
            icon: const Icon(Icons.settings_outlined),
            onPressed: () => Navigator.push(
                context,
                MaterialPageRoute(
                    builder: (_) => const SettingsScreen())),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 4, 16, 96),
        children: [
          Center(
            child: MonthSelector(
              year: _month.year,
              month: _month.month,
              onChanged: (d) => setState(() => _month = d),
            ),
          ),
          const SizedBox(height: 16),
          if (data.dueReminders.isNotEmpty) ...[
            _dueBanner(tt, theme, data),
            const SizedBox(height: 12),
          ],
          HeroSummaryCard(
            stats: stats,
            symbol: symbol,
            monthLabel: monthLabel,
          ),
          const SizedBox(height: 16),
          Row(children: [
            QuickAction(
              label: tt.t('add_expense'),
              icon: Icons.remove_shopping_cart_outlined,
              color: AppTheme.expenseColor,
              onTap: () =>
                  TransactionSheet.open(context, initialType: 'expense'),
            ),
            const SizedBox(width: 8),
            QuickAction(
              label: tt.t('add_income'),
              icon: Icons.add_card_outlined,
              color: AppTheme.incomeColor,
              onTap: () => TransactionSheet.open(context, initialType: 'income'),
            ),
            const SizedBox(width: 8),
            QuickAction(
              label: tt.t('add_transfer'),
              icon: Icons.swap_horiz,
              color: theme.colorScheme.tertiary,
              onTap: () =>
                  TransactionSheet.open(context, initialType: 'transfer'),
            ),
            const SizedBox(width: 8),
            QuickAction(
              label: tt.t('add_goal'),
              icon: Icons.flag_outlined,
              color: theme.colorScheme.primary,
              onTap: () => widget.onGoToTab(3),
            ),
          ]),
          const SizedBox(height: 8),
          _budgetSection(tt, theme, data, stats, symbol),
          if (topGoals.isNotEmpty) ...[
            SectionHeader(
                title: tt.t('active_goals'),
                actionLabel: tt.t('view_all'),
                onAction: () => widget.onGoToTab(3)),
            ...topGoals.map((g) => Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: GoalMiniCard(
                    goal: g,
                    progress: data.goalProgress(g),
                    savedCents: data.savedCentsFor(g.id),
                    symbol: symbol,
                  ),
                )),
          ],
          SectionHeader(
              title: tt.t('recent_transactions'),
              actionLabel: tt.t('view_all'),
              onAction: () => widget.onGoToTab(1)),
          if (recent.isEmpty)
            EmptyState(
              icon: Icons.receipt_long_outlined,
              title: tt.t('no_transactions_yet'),
              subtitle: tt.t('no_transactions_hint'),
              actionLabel: tt.t('add_expense'),
              onAction: () =>
                  TransactionSheet.open(context, initialType: 'expense'),
            )
          else
            ...recent.map((t) => _tileFor(t, data, tt, symbol)),
        ],
      ),
    );
  }

  Widget _tileFor(AppTransaction t, AppData data, AppText tt, String symbol) {
    final cat = data.categoryById(t.categoryId);
    return Card(
      margin: const EdgeInsets.only(bottom: 6),
      child: TransactionTile(
        tx: t,
        categoryName: cat != null
            ? (cat.nameKey != null ? tt.t(cat.nameKey!) : cat.name)
            : null,
        categoryIcon: cat?.icon ?? 'category',
        categoryColor: cat?.colorValue ?? 0xFF9E9E9E,
        accountName: data.accountById(t.accountId)?.name,
        symbol: symbol,
        onTap: () => TransactionSheet.open(context, existing: t),
      ),
    );
  }

  Widget _dueBanner(AppText tt, ThemeData theme, AppData data) {
    return Material(
      color: const Color(0xFFF2A33C).withOpacity(0.14),
      borderRadius: BorderRadius.circular(14),
      child: InkWell(
        borderRadius: BorderRadius.circular(14),
        onTap: () => Navigator.push(context,
            MaterialPageRoute(builder: (_) => const RecurringScreen())),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
          child: Row(children: [
            const Icon(Icons.alarm, color: Color(0xFFB57A17), size: 22),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                '${tt.t('due_now')} — ${data.dueReminders.length}',
                style: theme.textTheme.titleSmall
                    ?.copyWith(fontWeight: FontWeight.w700),
              ),
            ),
            const Icon(Icons.chevron_left, color: Color(0xFFB57A17)),
          ]),
        ),
      ),
    );
  }

  Widget _budgetSection(AppText tt, ThemeData theme, AppData data,
      MonthStats stats, String symbol) {
    if (stats.budgetTotalCents == null) {
      return Card(
        child: ListTile(
          leading: Icon(Icons.track_changes_outlined,
              color: theme.colorScheme.primary),
          title: Text(tt.t('no_budget_yet'),
              style: theme.textTheme.titleSmall
                  ?.copyWith(fontWeight: FontWeight.w700)),
          trailing: TextButton(
            onPressed: () => widget.onGoToTab(2),
            child: Text(tt.t('set_budget')),
          ),
        ),
      );
    }

    // أكثر الفئات استهلاكاً للسقف.
    final overspent = <String>[];
    for (final b in data.budgets) {
      if (b.year != _month.year || b.month != _month.month || b.categoryId == 0) {
        continue;
      }
      final spent = stats.expenseByCategory[b.categoryId] ?? 0;
      if (b.limitCents > 0 && spent > b.limitCents) {
        final cat = data.categoryById(b.categoryId);
        if (cat != null) {
          overspent.add(cat.nameKey != null ? tt.t(cat.nameKey!) : cat.name);
        }
      }
    }

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(children: [
              Icon(Icons.track_changes_outlined,
                  size: 18, color: theme.colorScheme.primary),
              const SizedBox(width: 8),
              Expanded(
                child: Text(tt.t('budget_total'),
                    style: theme.textTheme.titleSmall
                        ?.copyWith(fontWeight: FontWeight.w700)),
              ),
              TextButton(
                onPressed: () => widget.onGoToTab(2),
                child: Text(tt.t('edit')),
              ),
            ]),
            const SizedBox(height: 4),
            BudgetBar(
                spentCents: stats.expenseCents,
                limitCents: stats.budgetTotalCents!),
            const SizedBox(height: 6),
            Text(
              '${Format.money(stats.expenseCents, symbol: symbol)} ${tt.t('budget_of')} ${Format.money(stats.budgetTotalCents!, symbol: symbol)}',
              style: theme.textTheme.bodySmall
                  ?.copyWith(color: theme.colorScheme.outline),
            ),
            if (overspent.isNotEmpty) ...[
              const SizedBox(height: 8),
              Wrap(
                spacing: 6,
                runSpacing: 6,
                children: overspent
                    .take(4)
                    .map((name) => Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 8, vertical: 3),
                          decoration: BoxDecoration(
                            color: AppTheme.dangerColor.withOpacity(0.12),
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Text('$name ⚠',
                              style: const TextStyle(
                                  fontSize: 11,
                                  color: Color(0xFFB23A3A),
                                  fontWeight: FontWeight.w700)),
                        ))
                    .toList(),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
