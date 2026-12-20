import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../core/category_presets.dart';
import '../core/format.dart';
import '../l10n/app_text.dart';
import '../models/account.dart';
import '../models/recurring.dart';
import '../providers/app_data.dart';
import '../providers/settings_provider.dart';
import '../widgets/common.dart';

/// شاشة العمليات المتكررة: فواتير ورواتب تتكرر تلقائياً أو بتذكير.
///
/// - «تسجيل تلقائي» يُسجَّل دون تدخل عند فتح التطبيق في موعده.
/// - «تذكير فقط» يظهر لافتة «مستحق الآن» ويسجّله المستخدم بضغطة.
class RecurringScreen extends StatelessWidget {
  const RecurringScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final tt = AppText.of(context);
    final theme = Theme.of(context);
    final data = context.watch<AppData>();
    final symbol = context.watch<SettingsProvider>().currencySymbol;

    final items = data.recurrings.toList()
      ..sort((a, b) {
        if (a.isActive != b.isActive) return a.isActive ? -1 : 1;
        return a.nextDate.compareTo(b.nextDate);
      });

    return Scaffold(
      appBar: AppBar(
        title: Text(tt.t('recurring_title'),
            style: theme.textTheme.titleLarge
                ?.copyWith(fontWeight: FontWeight.w800)),
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => RecurringSheet.open(context),
        icon: const Icon(Icons.add),
        label: Text(tt.t('add')),
      ),
      body: items.isEmpty
          ? EmptyState(
              icon: Icons.repeat,
              title: tt.t('no_recurring'),
              subtitle: tt.t('no_recurring_hint'),
              actionLabel: tt.t('add'),
              onAction: () => RecurringSheet.open(context),
            )
          : ListView(
              padding: const EdgeInsets.fromLTRB(16, 4, 16, 96),
              children: [
                for (final r in items) _card(context, tt, theme, data, r, symbol),
              ],
            ),
    );
  }

  Widget _card(BuildContext context, AppText tt, ThemeData theme,
      AppData data, Recurring r, String symbol) {
    final cat = data.categoryById(r.categoryId);
    final acc = data.accountById(r.accountId);
    final isDue = r.isActive && !r.nextDate.isAfter(DateTime.now());
    final color = Color(cat?.colorValue ?? 0xFF9E9E9E);

    String freqLabel(String f) => switch (f) {
          'daily' => tt.t('freq_daily'),
          'weekly' => tt.t('freq_weekly'),
          'yearly' => tt.t('freq_yearly'),
          _ => tt.t('freq_monthly'),
        };
    final everyLabel = r.intervalN <= 1
        ? freqLabel(r.frequency)
        : '${tt.t('every')} ${r.intervalN} ${freqLabel(r.frequency)}';

    return Card(
      margin: const EdgeInsets.only(bottom: 8),
      child: Opacity(
        opacity: r.isActive ? 1 : 0.55,
        child: Column(
          children: [
            ListTile(
              leading: CategoryAvatar(
                  icon: cat?.icon ?? 'category',
                  colorValue: cat?.colorValue ?? 0xFF9E9E9E),
              title: Row(children: [
                Expanded(
                  child: Text(
                    cat != null
                        ? (cat.nameKey != null ? tt.t(cat.nameKey!) : cat.name)
                        : tt.t('recurring_title'),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.titleSmall
                        ?.copyWith(fontWeight: FontWeight.w700),
                  ),
                ),
                const SizedBox(width: 6),
                Text(
                  '${r.type == 'income' ? '+' : '-'}'
                  '${Format.money(r.amountCents, symbol: symbol)}',
                  style: theme.textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.w800,
                    color: r.type == 'income'
                        ? const Color(0xFF2E9E5B)
                        : const Color(0xFFE05252),
                  ),
                ),
              ]),
              subtitle: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const SizedBox(height: 2),
                  Text(
                    [
                      everyLabel,
                      if (acc != null) acc.name,
                      '${tt.t('next_run')}: ${Format.dayMonth(r.nextDate, ar: tt.isAr)}',
                    ].join(' • '),
                    style: theme.textTheme.bodySmall
                        ?.copyWith(color: theme.colorScheme.outline),
                  ),
                  const SizedBox(height: 6),
                  Row(children: [
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 8, vertical: 2),
                      decoration: BoxDecoration(
                        color: (r.autoRecord
                                ? const Color(0xFF2E9E5B)
                                : const Color(0xFFF2A33C))
                            .withOpacity(0.14),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Text(
                        r.autoRecord
                            ? tt.t('auto_record')
                            : tt.t('reminder_only'),
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                          color: r.autoRecord
                              ? const Color(0xFF1F7A46)
                              : const Color(0xFFB57A17),
                        ),
                      ),
                    ),
                    if (isDue) ...[
                      const SizedBox(width: 6),
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 8, vertical: 2),
                        decoration: BoxDecoration(
                          color: theme.colorScheme.errorContainer
                              .withOpacity(0.5),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Text(tt.t('due_now'),
                            style: TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.w700,
                                color: theme.colorScheme.error)),
                      ),
                    ],
                  ]),
                ],
              ),
              trailing: Switch(
                value: r.isActive,
                onChanged: (_) => context.read<AppData>().toggleRecurring(r),
              ),
            ),
            Row(mainAxisAlignment: MainAxisAlignment.end, children: [
              if (isDue)
                TextButton.icon(
                  icon: const Icon(Icons.check_circle_outline, size: 18),
                  label: Text(tt.t('record_now')),
                  onPressed: () async {
                    await context.read<AppData>().recordRecurringNow(r.id);
                    if (!context.mounted) return;
                    showAppSnack(context, tt.t('saved'));
                  },
                ),
              TextButton.icon(
                icon: const Icon(Icons.edit_outlined, size: 18),
                label: Text(tt.t('edit'));
                onPressed: () => RecurringSheet.open(context, existing: r),
              ),
              IconButton(
                icon: Icon(Icons.delete_outline,
                    size: 20, color: theme.colorScheme.error),
                tooltip: tt.t('delete'),
                onPressed: () async {
                  final ok = await confirmDialog(
                    context,
                    title: tt.t('delete'),
                    message: tt.t('delete_recurring_q'),
                    confirmLabel: tt.t('delete'),
                  );
                  if (ok && context.mounted) {
                    await context.read<AppData>().deleteRecurring(r.id);
                  }
                },
              ),
              const SizedBox(width: 4),
            ]),
          ],
        ),
      ),
    );
  }
}

/// نموذج إضافة/تعديل عملية متكررة.
class RecurringSheet extends StatefulWidget {
  final Recurring? existing;

  const RecurringSheet({super.key, this.existing});

  static Future<void> open(BuildContext context, {Recurring? existing}) {
    return showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(28))),
      builder: (_) => RecurringSheet(existing: existing),
    );
  }

  @override
  State<RecurringSheet> createState() => _RecurringSheetState();
}

class _RecurringSheetState extends State<RecurringSheet> {
  late String _type;
  final _amountCtrl = TextEditingController();
  int? _categoryId;
  int? _accountId;
  late String _frequency;
  late int _intervalN;
  late DateTime _startDate;
  DateTime? _endDate;
  late bool _autoRecord;
  final _noteCtrl = TextEditingController();

  @override
  void initState() {
    super.initState();
    final e = widget.existing;
    _type = e?.type ?? 'expense';
    _frequency = e?.frequency ?? 'monthly';
    _intervalN = e?.intervalN ?? 1;
    _startDate = e?.startDate ?? DateTime.now();
    _endDate = e?.endDate;
    _autoRecord = e?.autoRecord ?? false;
    _categoryId = e?.categoryId;
    _accountId = e?.accountId;
    if (e != null) {
      _amountCtrl.text = (e.amountCents / 100).toStringAsFixed(2);
      _noteCtrl.text = e.note ?? '';
    }
  }

  @override
  void dispose() {
    _amountCtrl.dispose();
    _noteCtrl.dispose();
    super.dispose();
  }

  Future<void> _pickDate({required bool isStart}) async {
    final now = DateTime.now();
    final initial = isStart ? _startDate : (_endDate ?? _startDate);
    final picked = await showDatePicker(
      context: context,
      initialDate: initial,
      firstDate: DateTime(now.year - 3),
      lastDate: DateTime(now.year + 5),
    );
    if (picked != null) {
      setState(() {
        if (isStart) {
          _startDate = picked;
        } else {
          _endDate = picked;
        }
      });
    }
  }

  Future<void> _save() async {
    final tt = AppText.of(context);
    final data = context.read<AppData>();
    final cents = Format.parseCents(_amountCtrl.text);
    if (cents == null || cents <= 0) {
      showAppSnack(context, tt.t('invalid_amount'));
      return;
    }
    if (_categoryId == null) {
      showAppSnack(context, tt.t('choose_category_first'));
      return;
    }
    final accounts =
        data.accounts.where((a) => !a.isArchived).toList();
    final accId = _accountId ??
        (accounts.isNotEmpty ? accounts.first.id : 0);

    final r = Recurring(
      id: widget.existing?.id ?? 0,
      type: _type,
      amountCents: cents,
      categoryId: _categoryId!,
      accountId: accId,
      frequency: _frequency,
      intervalN: _intervalN,
      startDate: _startDate,
      endDate: _endDate,
      nextDate: _startDate,
      autoRecord: _autoRecord,
      isActive: widget.existing?.isActive ?? true,
      note: _noteCtrl.text.trim().isEmpty ? null : _noteCtrl.text.trim(),
      createdAt: widget.existing?.createdAt ?? DateTime.now(),
    );
    // عند التعديل: نحافظ على الموعد القادم كما هو.
    // عند الإنشاء: الموعد القادم = تاريخ البدء (وإن مضى صار «مستحقاً الآن»).
    final withNext = r.copyWith(
        nextDate: widget.existing != null
            ? widget.existing!.nextDate
            : (_startDate.isBefore(DateTime.now())
                ? DateTime.now()
                : _startDate));

    if (widget.existing != null) {
      await data.updateRecurring(withNext);
    } else {
      await data.addRecurring(withNext);
    }
    if (!mounted) return;
    Navigator.pop(context);
    showAppSnack(context, tt.t('saved'));
  }

  @override
  Widget build(BuildContext context) {
    final tt = AppText.of(context);
    final theme = Theme.of(context);
    final data = context.watch<AppData>();
    final accounts =
        data.accounts.where((a) => !a.isArchived).toList();
    final cats =
        data.categories.where((c) => c.type == _type && !c.isArchived).toList();
    if (_categoryId == null && cats.isNotEmpty) _categoryId = cats.first.id;
    if (_accountId == null && accounts.isNotEmpty) {
      _accountId = accounts.first.id;
    }

    return Padding(
      padding: EdgeInsets.only(
          left: 20, right: 20, top: 12,
          bottom: MediaQuery.of(context).viewInsets.bottom + 24),
      child: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          mainAxisSize: MainAxisSize.min,
          children: [
            Center(
              child: Container(
                width: 44,
                height: 4,
                decoration: BoxDecoration(
                    color: theme.colorScheme.outlineVariant,
                    borderRadius: BorderRadius.circular(2)),
              ),
            ),
            const SizedBox(height: 14),
            Text(
              tt.t('recurring_title'),
              textAlign: TextAlign.center,
              style: theme.textTheme.titleLarge
                  ?.copyWith(fontWeight: FontWeight.w800),
            ),
            const SizedBox(height: 14),
            Row(children: [
              Expanded(
                child: _choiceChip(
                  tt.t('expense'),
                  _type == 'expense',
                  const Color(0xFFE05252),
                  () => setState(() {
                    _type = 'expense';
                    _categoryId = null;
                  }),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _choiceChip(
                  tt.t('income'),
                  _type == 'income',
                  const Color(0xFF2E9E5B),
                  () => setState(() {
                    _type = 'income';
                    _categoryId = null;
                  }),
                ),
              ),
            ]),
            const SizedBox(height: 14),
            TextField(
              controller: _amountCtrl,
              keyboardType:
                  const TextInputType.numberWithOptions(decimal: true),
              decoration: InputDecoration(
                labelText: tt.t('amount'),
                border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(14)),
                contentPadding:
                    const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
              ),
            ),
            const SizedBox(height: 14),
            // الفئة
            Text(tt.t('choose_category'),
                style: theme.textTheme.bodySmall
                    ?.copyWith(color: theme.colorScheme.outline)),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: cats.map((c) {
                final selected = _categoryId == c.id;
                final color = Color(c.colorValue);
                return InkWell(
                  borderRadius: BorderRadius.circular(12),
                  onTap: () => setState(() => _categoryId = c.id),
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 12, vertical: 8),
                    decoration: BoxDecoration(
                      color: selected
                          ? color.withOpacity(0.18)
                          : Colors.transparent,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                          color: selected
                              ? color
                              : theme.colorScheme.outlineVariant,
                          width: selected ? 1.6 : 1),
                    ),
                    child: Row(mainAxisSize: MainAxisSize.min, children: [
                      Icon(iconOf(c.icon), size: 16, color: color),
                      const SizedBox(width: 6),
                      Text(
                          c.nameKey != null
                              ? tt.t(c.nameKey!)
                              : c.name,
                          style: theme.textTheme.bodyMedium
                              ?.copyWith(fontWeight: FontWeight.w600)),
                    ]),
                  ),
                );
              }).toList(),
            ),
            const SizedBox(height: 14),
            if (accounts.isNotEmpty)
              _accountDropdown(tt, theme, accounts),
            if (accounts.isNotEmpty) const SizedBox(height: 14),
            // الدورية + كل X
            Row(children: [
              Expanded(
                flex: 2,
                child: DropdownButtonFormField<String>(
                  value: _frequency,
                  decoration: InputDecoration(
                    labelText: tt.t('frequency'),
                    border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(14)),
                    contentPadding: const EdgeInsets.symmetric(
                        horizontal: 14, vertical: 12),
                  ),
                  items: [
                    DropdownMenuItem(
                        value: 'daily', child: Text(tt.t('freq_daily'))),
                    DropdownMenuItem(
                        value: 'weekly', child: Text(tt.t('freq_weekly'))),
                    DropdownMenuItem(
                        value: 'monthly', child: Text(tt.t('freq_monthly'))),
                    DropdownMenuItem(
                        value: 'yearly', child: Text(tt.t('freq_yearly'))),
                  ],
                  onChanged: (v) =>
                      setState(() => _frequency = v ?? 'monthly'),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: DropdownButtonFormField<int>(
                  value: _intervalN,
                  decoration: InputDecoration(
                    labelText: tt.t('every'),
                    border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(14)),
                    contentPadding: const EdgeInsets.symmetric(
                        horizontal: 14, vertical: 12),
                  ),
                  items: [1, 2, 3, 6, 12]
                      .map((n) => DropdownMenuItem(
                          value: n, child: Text('$n')))
                      .toList(),
                  onChanged: (v) => setState(() => _intervalN = v ?? 1),
                ),
              ),
            ]),
            const SizedBox(height: 14),
            InkWell(
              borderRadius: BorderRadius.circular(14),
              onTap: () => _pickDate(isStart: true),
              child: Container(
                padding: const EdgeInsets.symmetric(
                    horizontal: 16, vertical: 12),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(14),
                  border:
                      Border.all(color: theme.colorScheme.outlineVariant),
                ),
                child: Row(children: [
                  Icon(Icons.play_circle_outline,
                      size: 18, color: theme.colorScheme.primary),
                  const SizedBox(width: 10),
                  Text(tt.t('start_date'),
                      style: theme.textTheme.bodyMedium
                          ?.copyWith(color: theme.colorScheme.outline)),
                  const Spacer(),
                  Text(Format.fullDate(_startDate, ar: tt.isAr),
                      style: theme.textTheme.titleSmall
                          ?.copyWith(fontWeight: FontWeight.w700)),
                ]),
              ),
            ),
            const SizedBox(height: 10),
            InkWell(
              borderRadius: BorderRadius.circular(14),
              onTap: () => _pickDate(isStart: false),
              child: Container(
                padding: const EdgeInsets.symmetric(
                    horizontal: 16, vertical: 12),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(
                    color: _endDate == null
                        ? theme.colorScheme.outlineVariant
                        : theme.colorScheme.primary,
                  ),
                ),
                child: Row(children: [
                  Icon(Icons.event_available,
                      size: 18, color: theme.colorScheme.primary),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(tt.t('end_date'),
                        style: theme.textTheme.bodyMedium
                            ?.copyWith(color: theme.colorScheme.outline)),
                  ),
                  Text(
                    _endDate == null
                        ? '—'
                        : Format.fullDate(_endDate!, ar: tt.isAr),
                    style: theme.textTheme.titleSmall
                        ?.copyWith(fontWeight: FontWeight.w700),
                  ),
                ]),
              ),
            ),
            const SizedBox(height: 14),
            // تسجيل تلقائي / تذكير فقط
            Row(children: [
              Expanded(
                child: _choiceChip(
                  tt.t('auto_record'),
                  _autoRecord,
                  const Color(0xFF2E9E5B),
                  () => setState(() => _autoRecord = true),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _choiceChip(
                  tt.t('reminder_only'),
                  !_autoRecord,
                  const Color(0xFFF2A33C),
                  () => setState(() => _autoRecord = false),
                ),
              ),
            ]),
            const SizedBox(height: 14),
            TextField(
              controller: _noteCtrl,
              decoration: InputDecoration(
                hintText: tt.t('note'),
                border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(14)),
                contentPadding:
                    const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
              ),
            ),
            const SizedBox(height: 16),
            FilledButton(
              onPressed: _save,
              style: FilledButton.styleFrom(
                  padding: const EdgeInsets.symmetric(vertical: 14)),
              child: Text(tt.t('save'),
                  style: const TextStyle(
                      fontSize: 16, fontWeight: FontWeight.w800)),
            ),
          ],
        ),
      ),
    );
  }

  Widget _accountDropdown(
      AppText tt, ThemeData theme, List<Account> accounts) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: theme.colorScheme.outlineVariant),
      ),
      child: DropdownButtonHideUnderline(
        child: DropdownButton<int?>(
          value: _accountId,
          isExpanded: true,
          hint: Text(tt.t('account')),
          items: accounts
              .map((a) => DropdownMenuItem<int?>(
                    value: a.id,
                    child: Text(a.name,
                        style: theme.textTheme.bodyMedium
                            ?.copyWith(fontWeight: FontWeight.w600)),
                  ))
              .toList(),
          onChanged: (v) => setState(() => _accountId = v),
        ),
      ),
    );
  }

  Widget _choiceChip(
      String label, bool selected, Color color, VoidCallback onTap) {
    final theme = Theme.of(context);
    return InkWell(
      borderRadius: BorderRadius.circular(12),
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 10),
        decoration: BoxDecoration(
          color: selected ? color.withOpacity(0.15) : Colors.transparent,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
              color: selected ? color : theme.colorScheme.outlineVariant,
              width: selected ? 1.6 : 1),
        ),
        child: Text(label,
            textAlign: TextAlign.center,
            style: theme.textTheme.titleSmall?.copyWith(
                fontWeight: FontWeight.w700,
                color: selected ? color : theme.colorScheme.outline)),
      ),
    );
  }
}
