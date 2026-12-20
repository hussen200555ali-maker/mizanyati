import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../core/format.dart';
import '../l10n/app_text.dart';
import '../models/category.dart';
import '../providers/app_data.dart';
import '../providers/settings_provider.dart';
import '../widgets/common.dart';

/// شاشة الميزانية: سقف إجمالي + سقوف الفئات بأشرطة ملونة + نسخ الشهر السابق.
class BudgetScreen extends StatefulWidget {
  const BudgetScreen({super.key});

  @override
  State<BudgetScreen> createState() => _BudgetScreenState();
}

class _BudgetScreenState extends State<BudgetScreen> {
  DateTime _month = DateTime.now();

  @override
  Widget build(BuildContext context) {
    final tt = AppText.of(context);
    final theme = Theme.of(context);
    final data = context.watch<AppData>();
    final symbol = context.watch<SettingsProvider>().currencySymbol;
    final stats = data.statsFor(_month.year, _month.month);

    final expenseCats = data.categories
        .where((c) => c.type == 'expense' && !c.isArchived)
        .toList();
    final hasAny = data.budgets
        .any((b) => b.year == _month.year && b.month == _month.month);

    return Scaffold(
      appBar: AppBar(
        title: Text(tt.t('tab_budget'),
            style: theme.textTheme.titleLarge
                ?.copyWith(fontWeight: FontWeight.w800)),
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
          _totalCard(tt, theme, stats, symbol),
          const SizedBox(height: 12),
          if (hasAny)
            Align(
              alignment: AlignmentDirectional.centerStart,
              child: TextButton.icon(
                icon: const Icon(Icons.copy_all_outlined, size: 18),
                label: Text(tt.t('copy_last_month')),
                onPressed: () async {
                  await data.copyBudgetsFromLastMonth(
                      _month.year, _month.month);
                  if (!context.mounted) return;
                  showAppSnack(context, tt.t('copied'));
                },
              ),
            ),
          SectionHeader(title: tt.t('budget_category_limit')),
          ...expenseCats.map((c) => _categoryRow(tt, theme, data, stats, c, symbol)),
        ],
      ),
    );
  }

  Widget _totalCard(AppText tt, ThemeData theme,
      MonthStats stats, String symbol) {
    final limit = stats.budgetTotalCents;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(children: [
              Icon(Icons.track_changes_outlined,
                  color: theme.colorScheme.primary),
              const SizedBox(width: 8),
              Expanded(
                child: Text(tt.t('budget_total_limit'),
                    style: theme.textTheme.titleMedium
                        ?.copyWith(fontWeight: FontWeight.w800)),
              ),
              TextButton(
                onPressed: () => _editLimit(tt, 0),
                child: Text(limit == null ? tt.t('set_budget') : tt.t('edit')),
              ),
            ]),
            if (limit != null) ...[
              const SizedBox(height: 8),
              Row(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text(Format.money(stats.expenseCents, symbol: symbol),
                      style: theme.textTheme.headlineSmall?.copyWith(
                          fontWeight: FontWeight.w800,
                          color: theme.colorScheme.error)),
                  const SizedBox(width: 6),
                  Text('/ ${Format.money(limit, symbol: symbol)}',
                      style: theme.textTheme.titleMedium?.copyWith(
                          color: theme.colorScheme.outline)),
                ],
              ),
              const SizedBox(height: 10),
              BudgetBar(spentCents: stats.expenseCents, limitCents: limit, height: 12),
            ],
          ],
        ),
      ),
    );
  }

  Widget _categoryRow(AppText tt, ThemeData theme, AppData data,
      MonthStats stats, AppCategory c, String symbol) {
    final budget = data.budgetFor(c.id, _month.year, _month.month);
    final spent = stats.expenseByCategory[c.id] ?? 0;
    final name = c.nameKey != null ? tt.t(c.nameKey!) : c.name;

    return Card(
      margin: const EdgeInsets.only(bottom: 8),
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: () => _editLimit(tt, c.id, current: budget?.limitCents),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
          child: Column(
            children: [
              Row(children: [
                CategoryAvatar(icon: c.icon, colorValue: c.colorValue, size: 38),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(name,
                      style: theme.textTheme.titleSmall
                          ?.copyWith(fontWeight: FontWeight.w700)),
                ),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    if (budget != null)
                      Text(
                        '${Format.money(spent, symbol: symbol)} / ${Format.money(budget.limitCents, symbol: symbol)}',
                        style: theme.textTheme.bodySmall
                            ?.copyWith(fontWeight: FontWeight.w700),
                      )
                    else
                      Text(
                        '${Format.money(spent, symbol: symbol)} — ${tt.t('no_budget_yet')}',
                        style: theme.textTheme.bodySmall
                            ?.copyWith(color: theme.colorScheme.outline),
                      ),
                  ],
                ),
              ]),
              if (budget != null) ...[
                const SizedBox(height: 8),
                BudgetBar(spentCents: spent, limitCents: budget.limitCents),
              ],
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _editLimit(AppText tt, int categoryId, {int? current}) async {
    final controller =
        TextEditingController(text: current == null ? '' : (current! / 100).toStringAsFixed(2));
    final result = await showModalBottomSheet<int>(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
      builder: (ctx) => Padding(
        padding: EdgeInsets.only(
            left: 20, right: 20, top: 16, bottom: MediaQuery.of(ctx).viewInsets.bottom + 20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              categoryId == 0 ? tt.t('budget_total_limit') : tt.t('budget_category_limit'),
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
            ),
            const SizedBox(height: 16),
            TextField(
              controller: controller,
              autofocus: true,
              keyboardType:
                  const TextInputType.numberWithOptions(decimal: true),
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 24, fontWeight: FontWeight.w800),
              decoration: InputDecoration(
                  border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(14)),
                  hintText: tt.t('enter_amount')),
            ),
            const SizedBox(height: 12),
            FilledButton(
              onPressed: () {
                final cents = Format.parseCents(controller.text);
                Navigator.pop(ctx, cents ?? 0);
              },
              child: Text(tt.t('save')),
            ),
            if (current != null)
              TextButton(
                onPressed: () => Navigator.pop(ctx, -1),
                child: Text(tt.t('delete')),
              ),
          ],
        ),
      ),
    );
    if (result == null) return;
    final data = context.read<AppData>();
    if (result == -1) {
      await data.setBudget(categoryId, _month.year, _month.month, 0);
    } else {
      await data.setBudget(categoryId, _month.year, _month.month, result);
    }
    if (!mounted) return;
    showAppSnack(context, tt.t('saved'));
  }
}
