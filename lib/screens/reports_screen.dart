import 'dart:io';

import 'package:flutter/material.dart';
import 'package:path_provider/path_provider.dart';
import 'package:provider/provider.dart';
import 'package:share_plus/share_plus.dart';

import '../core/app_theme.dart';
import '../core/format.dart';
import '../l10n/app_text.dart';
import '../providers/app_data.dart';
import '../providers/settings_provider.dart';
import '../widgets/charts.dart';
import '../widgets/common.dart';

/// التقارير: رسوم + إحصاءات + كشف الصرف الجانبي + مقارنة الأشهر.
class ReportsScreen extends StatefulWidget {
  const ReportsScreen({super.key});

  @override
  State<ReportsScreen> createState() => _ReportsScreenState();
}

class _ReportsScreenState extends State<ReportsScreen> {
  DateTime _month = DateTime.now();

  @override
  Widget build(BuildContext context) {
    final tt = AppText.of(context);
    final theme = Theme.of(context);
    final data = context.watch<AppData>();
    final settings = context.watch<SettingsProvider>();
    final symbol = settings.currencySymbol;

    final stats = data.statsFor(_month.year, _month.month);
    final prev = data.statsFor(
        _month.month == 1 ? _month.year - 1 : _month.year,
        _month.month == 1 ? 12 : _month.month - 1);

    String compact(int cents) => Format.moneyCompact(cents, symbol: symbol);

    // توزيع الفئات (أعلى 6 + أخرى).
    final entries = <MapEntry<int, int>>[];
    stats.expenseByCategory.forEach((k, v) => entries.add(MapEntry(k, v)));
    entries.sort((a, b) => b.value.compareTo(a.value));
    final top = entries.take(6).toList();
    final restTotal = entries.skip(6).fold<int>(0, (a, e) => a + e.value);
    final slices = <DonutSlice>[
      for (final e in top)
        DonutSlice(
            e.value,
            Color(data.categoryById(e.key)?.colorValue ?? 0xFF9E9E9E),
            _catName(data, tt, e.key)),
      if (restTotal > 0) DonutSlice(restTotal, const Color(0xFFB8C4C2), tt.t('cat_other')),
    ];

    // آخر 6 أشهر.
    final bars = <BarMonth>[];
    for (var i = 5; i >= 0; i--) {
      final m = DateTime(_month.year, _month.month - i);
      final s = data.statsFor(m.year, m.month);
      bars.add(BarMonth(Format.monthName(m.month, ar: tt.isAr),
          s.incomeCents, s.expenseCents));
    }

    // أعلى الفئات غير الضرورية.
    final nonEssByCat = <int, int>{};
    for (final t in data.transactionsOfMonth(_month.year, _month.month)) {
      if (t.type == 'expense' && !t.isEssential && t.categoryId != null) {
        nonEssByCat[t.categoryId!] =
            (nonEssByCat[t.categoryId!] ?? 0) + t.amountCents;
      }
    }
    final nonEssList = nonEssByCat.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));

    final expenseDelta = prev.expenseCents == 0
        ? null
        : (stats.expenseCents - prev.expenseCents) / prev.expenseCents;

    return Scaffold(
      appBar: AppBar(
        title: Text(tt.t('reports_title'),
            style: theme.textTheme.titleLarge
                ?.copyWith(fontWeight: FontWeight.w800)),
      ),
      body: stats.expenseCents == 0 && stats.incomeCents == 0
          ? EmptyState(
              icon: Icons.insights_outlined,
              title: tt.t('no_data'),
              subtitle: tt.t('no_transactions_hint'),
            )
          : ListView(
              padding: const EdgeInsets.fromLTRB(16, 4, 16, 96),
              children: [
                Center(
                  child: MonthSelector(
                    year: _month.year,
                    month: _month.month,
                    onChanged: (d) => setState(() => _month = d),
                  ),
                ),
                const SizedBox(height: 14),
                Row(children: [
                  Expanded(child: StatCard(
                      label: tt.t('income_month'),
                      value: Format.money(stats.incomeCents, symbol: symbol),
                      icon: Icons.south_west,
                      color: AppTheme.incomeColor)),
                  const SizedBox(width: 8),
                  Expanded(child: StatCard(
                      label: tt.t('expense_month'),
                      value: Format.money(stats.expenseCents, symbol: symbol),
                      icon: Icons.north_east,
                      color: AppTheme.expenseColor)),
                ]),
                const SizedBox(height: 8),
                Row(children: [
                  Expanded(child: StatCard(
                      label: tt.t('remaining'),
                      value: Format.money(stats.remainingCents, symbol: symbol),
                      icon: Icons.account_balance_wallet_outlined,
                      color: theme.colorScheme.primary)),
                  const SizedBox(width: 8),
                  Expanded(child: StatCard(
                      label: tt.t('savings_rate'),
                      value: Format.percent(stats.savingsRatio),
                      icon: Icons.savings_outlined,
                      color: const Color(0xFF8B7BD8))),
                ]),
                const SizedBox(height: 8),
                Row(children: [
                  Expanded(child: StatCard(
                      label: tt.t('daily_average'),
                      value: Format.money(
                          data.dailyAverage(_month.year, _month.month, stats),
                          symbol: symbol),
                      icon: Icons.calendar_view_day_outlined,
                      color: const Color(0xFFE8A13C))),
                  const SizedBox(width: 8),
                  Expanded(child: StatCard(
                      label: tt.t('vs_last_month'),
                      value: expenseDelta == null
                          ? '—'
                          : '${expenseDelta > 0 ? tt.t('increased') : tt.t('decreased')} ${Format.percent(expenseDelta.abs())}',
                      icon: expenseDelta != null && expenseDelta > 0
                          ? Icons.trending_up
                          : Icons.trending_down,
                      color: expenseDelta != null && expenseDelta > 0
                          ? AppTheme.expenseColor
                          : AppTheme.incomeColor)),
                ]),

                // ── الصرف الجانبي (غير ضروري) ──
                SectionHeader(title: tt.t('side_spending'));
                Card(
                  color: stats.nonEssentialCents > 0
                      ? const Color(0xFFF2A33C).withOpacity(0.08)
                      : null,
                  child: Padding(
                    padding: const EdgeInsets.all(14),
                    child: stats.nonEssentialCents == 0
                        ? Row(children: [
                            const Icon(Icons.verified_outlined,
                                color: AppTheme.okColor),
                            const SizedBox(width: 10),
                            Expanded(
                                child: Text(tt.t('no_side_spending'),
                                    style: theme.textTheme.titleSmall?.copyWith(
                                        fontWeight: FontWeight.w700))),
                          ])
                        : Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(children: [
                                const Icon(Icons.local_cafe_outlined,
                                    color: Color(0xFFB57A17)),
                                const SizedBox(width: 10),
                                Expanded(
                                  child: Text(
                                    '${Format.money(stats.nonEssentialCents, symbol: symbol)} (${Format.percent(stats.nonEssentialRatio)} ${tt.t('of_expense')})',
                                    style: theme.textTheme.titleMedium?.copyWith(
                                        fontWeight: FontWeight.w800,
                                        color: const Color(0xFFB57A17)),
                                  ),
                                ),
                              ]),
                              const SizedBox(height: 6),
                              Text(tt.t('side_spending_hint'),
                                  style: theme.textTheme.bodySmall?.copyWith(
                                      color: theme.colorScheme.outline)),
                              if (nonEssList.isNotEmpty) ...[
                                const SizedBox(height: 10),
                                BudgetBar(
                                  spentCents: stats.nonEssentialCents,
                                  limitCents: stats.expenseCents,
                                  colorOverride: const Color(0xFFF2A33C),
                                ),
                                const SizedBox(height: 8),
                                Text(
                                  '${tt.t('side_top')}: ${_catName(data, tt, nonEssList.first.key)} (${Format.money(nonEssList.first.value, symbol: symbol)})',
                                  style: theme.textTheme.bodySmall?.copyWith(
                                      fontWeight: FontWeight.w700,
                                      color: const Color(0xFFB57A17)),
                                ),
                              ],
                            ],
                          ),
                  ),
                ),

                // ── الرسم الدائري ──
                if (slices.isNotEmpty) ...[
                  SectionHeader(title: tt.t('expense_by_category'));
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(14),
                      child: Column(children: [
                        DonutChart(
                          slices: slices,
                          centerLabel: tt.t('expense_month'),
                          centerValue:
                              Format.moneyCompact(stats.expenseCents, symbol: symbol),
                        ),
                        const SizedBox(height: 8),
                        ...slices.map((s) => Padding(
                              padding:
                                  const EdgeInsets.symmetric(vertical: 3),
                              child: Row(children: [
                                Container(
                                    width: 10,
                                    height: 10,
                                    decoration: BoxDecoration(
                                        color: s.color,
                                        shape: BoxShape.circle)),
                                const SizedBox(width: 8),
                                Expanded(child: Text(s.label,
                                    style: theme.textTheme.bodySmall)),
                                Text(
                                    '${Format.money(s.value, symbol: symbol)} (${Format.percent(stats.expenseCents <= 0 ? 0 : s.value / stats.expenseCents)})',
                                    style: theme.textTheme.bodySmall?.copyWith(
                                        fontWeight: FontWeight.w700)),
                              ]),
                            )),
                      ]),
                    ),
                  ),
                ],

                // ── أعمدة آخر 6 أشهر ──
                SectionHeader(title: tt.t('last_6_months'));
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(14),
                    child: MonthlyBarsChart(
                      months: bars,
                      incomeLabel: tt.t('income_month'),
                      expenseLabel: tt.t('expense_month'),
                      compact: compact,
                    ),
                  ),
                ),

                // ── الصرف اليومي ──
                SectionHeader(title: tt.t('daily_spending'));
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(14),
                    child: DailyLineChart(
                        dailyValues: stats.dailyExpense, compact: compact),
                  ),
                ),

                // ── أعلى 3 فئات ──
                if (top.isNotEmpty) ...[
                  SectionHeader(title: tt.t('top_categories'));
                  ...top.take(3).toList().asMap().entries.map((e) => Card(
                        margin: const EdgeInsets.only(bottom: 6),
                        child: ListTile(
                          leading: CircleAvatar(
                            backgroundColor: theme.colorScheme.surfaceContainerHighest,
                            child: Text('${e.key + 1}',
                                style: const TextStyle(
                                    fontWeight: FontWeight.w800)),
                          ),
                          title: Text(_catName(data, tt, e.value.key),
                              style: theme.textTheme.titleSmall
                                  ?.copyWith(fontWeight: FontWeight.w700)),
                          trailing: Text(
                            '${Format.money(e.value.value, symbol: symbol)} (${Format.percent(stats.expenseCents <= 0 ? 0 : e.value.value / stats.expenseCents)})',
                            style: theme.textTheme.titleSmall?.copyWith(
                                fontWeight: FontWeight.w800,
                                color: AppTheme.expenseColor),
                          ),
                        ),
                      )),
                ],

                const SizedBox(height: 8),
                OutlinedButton.icon(
                  onPressed: () => _exportCsv(context, tt, data),
                  icon: const Icon(Icons.file_download_outlined, size: 18),
                  label: Text(tt.t('export_csv')),
                ),
              ],
            ),
    );
  }

  String _catName(AppData data, AppText tt, int id) {
    final c = data.categoryById(id);
    if (c == null) return tt.t('cat_other');
    return c.nameKey != null ? tt.t(c.nameKey!) : c.name;
  }

  Future<void> _exportCsv(BuildContext context, AppText tt, AppData data) async {
    final txs = data.transactionsOfMonth(_month.year, _month.month);
    final buffer = StringBuffer();
    buffer.writeln(
        'date,type,category,account,amount,essential,note');
    for (final t in txs) {
      final cat = _catName(data, tt, t.categoryId ?? 0);
      final acc = data.accountById(t.accountId)?.name ?? '';
      final note = (t.note ?? '').replaceAll('"', '""');
      final date = '${t.date.year}-${t.date.month.toString().padLeft(2, '0')}-${t.date.day.toString().padLeft(2, '0')}';
      final amount = (t.amountCents / 100).toStringAsFixed(2);
      final essential = t.type == 'expense' ? (t.isEssential ? 'yes' : 'no') : '';
      buffer.writeln('$date,${t.type},"$cat","$acc",$amount,$essential,"$note"');
    }
    final dir = await getApplicationDocumentsDirectory();
    final file = File(
        '${dir.path}/mizanyati_${_month.year}_${_month.month.toString().padLeft(2, '0')}.csv');
    await file.writeAsString('\uFEFF${buffer.toString()}', flush: true);
    if (!context.mounted) return;
    showAppSnack(context, tt.t('exported'));
    await Share.shareXFiles([XFile(file.path)],
        text: 'mizanyati export');
  }
}
