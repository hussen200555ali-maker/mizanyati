import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../core/format.dart';
import '../l10n/app_text.dart';
import '../models/transaction.dart';
import '../providers/app_data.dart';
import '../providers/settings_provider.dart';
import '../widgets/common.dart';
import '../widgets/transaction_tile.dart';
import 'transaction_sheet.dart';

/// شاشة العمليات: بحث + فلاتر + تجميع بالأيام + حذف بسحبة مع تراجع.
class TransactionsScreen extends StatefulWidget {
  const TransactionsScreen({super.key});

  @override
  State<TransactionsScreen> createState() => _TransactionsScreenState();
}

class _TransactionsScreenState extends State<TransactionsScreen> {
  String _query = '';
  int? _filterCategoryId;
  int? _filterAccountId;
  String _period = 'this_month'; // this_month | last_month | all
  int? _essential; // null = الكل، 1 = ضروري، 0 = غير ضروري

  @override
  Widget build(BuildContext context) {
    final tt = AppText.of(context);
    final theme = Theme.of(context);
    final data = context.watch<AppData>();
    final symbol = context.watch<SettingsProvider>().currencySymbol;

    final now = DateTime.now();
    final filtered = data.transactions.where((t) {
      if (_query.isNotEmpty) {
        final cat = data.categoryById(t.categoryId);
        final catName = cat?.name ?? '';
        final q = _query.toLowerCase();
        if (!(t.note ?? '').toLowerCase().contains(q) &&
            !catName.toLowerCase().contains(q) &&
            !(cat?.nameKey ?? '').toLowerCase().contains(q)) {
          return false;
        }
      }
      if (_filterCategoryId != null && t.categoryId != _filterCategoryId) {
        return false;
      }
      if (_filterAccountId != null && t.accountId != _filterAccountId) {
        return false;
      }
      if (_essential != null &&
          t.type == 'expense' &&
          (t.isEssential ? 1 : 0) != _essential) {
        return false;
      }
      if (_period == 'this_month') {
        return t.date.year == now.year && t.date.month == now.month;
      }
      if (_period == 'last_month') {
        final last = DateTime(now.year, now.month - 1);
        return t.date.year == last.year && t.date.month == last.month;
      }
      return true;
    }).toList();

    // تجميع بالأيام.
    final groups = <_DayGroup>[];
    for (final t in filtered) {
      if (groups.isNotEmpty && _sameDay(groups.last.day, t.date)) {
        groups.last.items.add(t);
        groups.last.totalCents += _counted(t);
      } else {
        groups.add(_DayGroup(t.date, [t], _counted(t)));
      }
    }

    final totalExpense = filtered
        .where((t) => t.type == 'expense')
        .fold<int>(0, (a, t) => a + t.amountCents);
    final totalIncome = filtered
        .where((t) => t.type == 'income')
        .fold<int>(0, (a, t) => a + t.amountCents);

    return Scaffold(
      appBar: AppBar(
        title: Text(tt.t('tab_transactions'),
            style: theme.textTheme.titleLarge
                ?.copyWith(fontWeight: FontWeight.w800)),
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
            child: TextField(
              onChanged: (v) => setState(() => _query = v),
              decoration: InputDecoration(
                hintText: tt.t('search_hint'),
                prefixIcon: const Icon(Icons.search),
                border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(14)),
                contentPadding: const EdgeInsets.symmetric(vertical: 10),
              ),
            ),
          ),
          SizedBox(
            height: 42,
            child: ListView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 16),
              children: [
                _filterChip(
                    label: tt.t('filter_period'),
                    value: switch (_period) {
                      'this_month' => tt.t('period_this_month'),
                      'last_month' => tt.t('period_last_month'),
                      _ => tt.t('period_all'),
                    },
                    onTap: () => _pickPeriod(tt)),
                const SizedBox(width: 8),
                _filterChip(
                    label: tt.t('filter_category'),
                    value: _filterCategoryId == null
                        ? tt.t('all')
                        : _categoryName(data, tt, _filterCategoryId!),
                    onTap: () => _pickCategory(tt, data)),
                const SizedBox(width: 8),
                _filterChip(
                    label: tt.t('filter_account'),
                    value: _filterAccountId == null
                        ? tt.t('all')
                        : data.accountById(_filterAccountId)?.name ?? '',
                    onTap: () => _pickAccount(tt, data)),
                const SizedBox(width: 8),
                _filterChip(
                    label: tt.t('essential_filter'),
                    value: _essential == null
                        ? tt.t('all')
                        : _essential == 1
                            ? tt.t('essential')
                            : tt.t('not_essential'),
                    onTap: () => _pickEssential(tt)),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
            child: Row(children: [
              Expanded(
                child: Text(
                  '${tt.t('results_count').replaceAll('{n}', '${filtered.length}')}',
                  style: theme.textTheme.bodySmall
                      ?.copyWith(color: theme.colorScheme.outline),
                ),
              ),
              Text(
                '${tt.t('income')}: ${Format.money(totalIncome, symbol: symbol)}  •  ${tt.t('expense')}: ${Format.money(totalExpense, symbol: symbol)}',
                style: theme.textTheme.bodySmall
                    ?.copyWith(fontWeight: FontWeight.w700),
              ),
            ]),
          ),
          Expanded(
            child: groups.isEmpty
                ? EmptyState(
                    icon: Icons.search_off,
                    title: tt.t('no_results'),
                    subtitle: tt.t('no_transactions_hint'),
                  )
                : ListView.builder(
                    padding: const EdgeInsets.fromLTRB(8, 4, 8, 96),
                    itemCount: groups.length,
                    itemBuilder: (context, i) {
                      final g = groups[i];
                      return Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Padding(
                            padding:
                                const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                            child: Row(children: [
                              Expanded(
                                child: Text(
                                  Format.relativeDay(g.day, ar: tt.isAr),
                                  style: theme.textTheme.titleSmall?.copyWith(
                                      fontWeight: FontWeight.w700),
                                ),
                              ),
                              if (g.totalCents > 0)
                                Text(
                                  '-${Format.money(g.totalCents, symbol: symbol)}',
                                  style: theme.textTheme.bodySmall?.copyWith(
                                      color: theme.colorScheme.error,
                                      fontWeight: FontWeight.w700),
                                ),
                            ]),
                          ),
                          ...g.items.map((t) => _dismissibleTile(t, data, tt, symbol)),
                        ],
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }

  int _counted(AppTransaction t) =>
      t.type == 'expense' ? t.amountCents : 0;

  bool _sameDay(DateTime a, DateTime b) =>
      a.year == b.year && a.month == b.month && a.day == b.day;

  String _categoryName(AppData data, AppText tt, int id) {
    final c = data.categoryById(id);
    if (c == null) return '';
    return c.nameKey != null ? tt.t(c.nameKey!) : c.name;
  }

  Widget _dismissibleTile(
      AppTransaction t, AppData data, AppText tt, String symbol) {
    final cat = data.categoryById(t.categoryId);
    return Dismissible(
      key: ValueKey('tx_${t.id}'),
      direction: DismissDirection.horizontal,
      background: Container(
        margin: const EdgeInsets.symmetric(vertical: 3, horizontal: 4),
        alignment: AlignmentDirectional.centerStart,
        padding: const EdgeInsetsDirectional.only(start: 20),
        decoration: BoxDecoration(
            color: const Color(0xFFE05252),
            borderRadius: BorderRadius.circular(12)),
        child:
            const Icon(Icons.delete_outline, color: Colors.white),
      ),
      confirmDismiss: (_) async {
        return await confirmDialog(context,
            title: tt.t('delete'),
            message: Format.money(t.amountCents),
            confirmLabel: tt.t('delete'));
      },
      onDismissed: (_) async {
        await data.deleteTransaction(t.id);
        if (!mounted) return;
        showAppSnack(context, tt.t('deleted'),
            undoLabel: tt.t('undo'), onUndo: () => data.restoreTransaction(t));
      },
      child: Card(
        margin: const EdgeInsets.symmetric(vertical: 3, horizontal: 4),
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
      ),
    );
  }

  Widget _filterChip({required String label, required String value, VoidCallback? onTap}) {
    final theme = Theme.of(context);
    return ActionChip(
      label: Text('$label: $value',
          style: theme.textTheme.bodySmall?.copyWith(fontWeight: FontWeight.w600)),
      onPressed: onTap ?? () {},
    );
  }

  Future<void> _pickPeriod(AppText tt) async {
    final options = {
      'this_month': tt.t('period_this_month'),
      'last_month': tt.t('period_last_month'),
      'all': tt.t('period_all'),
    };
    final result = await _optionsSheet(tt.t('filter_period'), options);
    if (result != null) setState(() => _period = result);
  }

  Future<void> _pickEssential(AppText tt) async {
    final options = {
      '': tt.t('all'),
      '1': tt.t('essential'),
      '0': tt.t('not_essential'),
    };
    final result = await _optionsSheet(tt.t('essential_filter'), options);
    if (result != null) {
      setState(() => _essential = result.isEmpty ? null : int.parse(result));
    }
  }

  Future<void> _pickCategory(AppText tt, AppData data) async {
    final options = <String, String>{};
    options[''] = tt.t('all');
    for (final c in data.categories.where((c) => !c.isArchived)) {
      options['${c.id}'] =
          c.nameKey != null ? tt.t(c.nameKey!) : c.name;
    }
    final result = await _optionsSheet(tt.t('filter_category'), options);
    if (result != null) {
      setState(() =>
          _filterCategoryId = result.isEmpty ? null : int.parse(result));
    }
  }

  Future<void> _pickAccount(AppText tt, AppData data) async {
    final options = <String, String>{};
    options[''] = tt.t('all');
    for (final a in data.accounts.where((a) => !a.isArchived)) {
      options['${a.id}'] = a.name;
    }
    final result = await _optionsSheet(tt.t('filter_account'), options);
    if (result != null) {
      setState(
          () => _filterAccountId = result.isEmpty ? null : int.parse(result));
    }
  }

  Future<String?> _optionsSheet(String title, Map<String, String> options) {
    final theme = Theme.of(context);
    return showModalBottomSheet<String>(
      context: context,
      shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
      builder: (ctx) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Padding(
              padding: const EdgeInsets.all(16),
              child: Text(title,
                  style: theme.textTheme.titleMedium
                      ?.copyWith(fontWeight: FontWeight.w800)),
            ),
            ...options.entries.map(
              (e) => ListTile(
                title: Text(e.value),
                onTap: () => Navigator.pop(ctx, e.key),
              ),
            ),
            const SizedBox(height: 8),
          ],
        ),
      ),
    );
  }
}

class _DayGroup {
  final DateTime day;
  final List<AppTransaction> items;
  int totalCents;

  _DayGroup(this.day, this.items, this.totalCents);
}
