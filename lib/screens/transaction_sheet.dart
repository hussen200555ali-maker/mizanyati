import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../core/category_presets.dart';
import '../core/format.dart';
import '../l10n/app_text.dart';
import '../models/account.dart';
import '../models/category.dart';
import '../models/transaction.dart';
import '../providers/app_data.dart';
import '../providers/settings_provider.dart';
import '../widgets/common.dart';

/// نموذج إضافة/تعديل عملية — مصروف / دخل / تحويل.
///
/// لوحة أرقام كبيرة تعمل بإبهام واحد: إضافة عملية في أقل من 5 ثوانٍ.
class TransactionSheet extends StatefulWidget {
  final AppTransaction? existing;
  final String initialType;
  final int? initialAmountCents;
  final String? initialNote;
  final int? initialAccountId;

  const TransactionSheet({
    super.key,
    this.existing,
    this.initialType = 'expense',
    this.initialAmountCents,
    this.initialNote,
    this.initialAccountId,
  });

  /// يفتح النموذج كـ BottomSheet.
  static Future<void> open(
    BuildContext context, {
    AppTransaction? existing,
    String initialType = 'expense',
    int? initialAmountCents,
    String? initialNote,
    int? initialAccountId,
  }) {
    return showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(28))),
      builder: (_) => TransactionSheet(
        existing: existing,
        initialType: initialType,
        initialAmountCents: initialAmountCents,
        initialNote: initialNote,
        initialAccountId: initialAccountId,
      ),
    );
  }

  @override
  State<TransactionSheet> createState() => _TransactionSheetState();
}

class _TransactionSheetState extends State<TransactionSheet> {
  late String _type;
  String _amountStr = '';
  int? _categoryId;
  int? _accountId;
  int? _toAccountId;
  late DateTime _date;
  bool _isEssential = true;
  late TextEditingController _noteCtrl;

  @override
  void initState() {
    super.initState();
    final e = widget.existing;
    _type = e?.type ?? widget.initialType;
    _date = e?.date ?? DateTime.now();
    _isEssential = e?.isEssential ?? true;
    _noteCtrl = TextEditingController(text: e?.note ?? widget.initialNote ?? '');
    if (e != null) {
      _amountStr = e.amountCents == 0
          ? ''
          : (e.amountCents / 100).toStringAsFixed(2);
      _categoryId = e.categoryId;
      _accountId = e.accountId;
      _toAccountId = e.toAccountId;
    } else {
      _amountStr = widget.initialAmountCents == null
          ? ''
          : (widget.initialAmountCents! / 100).toStringAsFixed(2);
      _accountId = widget.initialAccountId;
    }
  }

  @override
  void dispose() {
    _noteCtrl.dispose();
    super.dispose();
  }

  void _key(String k) {
    setState(() {
      if (k == '<') {
        if (_amountStr.isNotEmpty) {
          _amountStr = _amountStr.substring(0, _amountStr.length - 1);
        }
      } else if (k == '.') {
        if (!_amountStr.contains('.')) {
          _amountStr = '${_amountStr.isEmpty ? '0' : _amountStr}.';
        }
      } else {
        if (_amountStr.contains('.')) {
          if (_amountStr.split('.')[1].length >= 2) return;
        } else if (_amountStr.replaceAll('-', '').length >= 8) return;
        _amountStr = _amountStr == '0' ? k : _amountStr + k;
      }
    });
  }

  Future<void> _pickDate() async {
    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: _date,
      firstDate: DateTime(now.year - 3),
      lastDate: DateTime(now.year + 3),
    );
    if (picked != null) {
      setState(() {
        _date = DateTime(picked.year, picked.month, picked.day, _date.hour,
            _date.minute);
      });
    }
  }

  Future<void> _save() async {
    final tt = AppText.of(context);
    final data = context.read<AppData>();
    final cents = Format.parseCents(_amountStr.isEmpty ? '0' : _amountStr);

    if (cents == null || cents <= 0) {
      showAppSnack(context, tt.t('invalid_amount'));
      return;
    }
    if (_type != 'transfer' && _categoryId == null) {
      showAppSnack(context, tt.t('choose_category_first'));
      return;
    }
    if (_type == 'transfer') {
      if (_accountId == null || _toAccountId == null) {
        showAppSnack(context, tt.t('choose_accounts'));
        return;
      }
      if (_accountId == _toAccountId) {
        showAppSnack(context, tt.t('same_account'));
        return;
      }
    }

    final now = DateTime.now();
    final tx = AppTransaction(
      id: widget.existing?.id ?? 0,
      type: _type,
      amountCents: cents,
      categoryId: _type == 'transfer' ? null : _categoryId,
      accountId: _accountId,
      toAccountId: _type == 'transfer' ? _toAccountId : null,
      date: _date,
      note: _noteCtrl.text.trim().isEmpty ? null : _noteCtrl.text.trim(),
      isEssential: _type == 'expense' ? _isEssential : true,
      recurringId: widget.existing?.recurringId,
      createdAt: widget.existing?.createdAt ?? now,
    );

    if (widget.existing != null) {
      await data.updateTransaction(tx);
    } else {
      await data.addTransaction(tx);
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
    final symbol = context.watch<SettingsProvider>().currencySymbol;
    final activeAccounts = data.accounts.where((a) => !a.isArchived).toList();

    if (_accountId == null && activeAccounts.isNotEmpty) {
      _accountId = activeAccounts.first.id;
    }
    if (_toAccountId == null && activeAccounts.length > 1) {
      _toAccountId =
          activeAccounts.firstWhere((a) => a.id != _accountId).id;
    }

    final cats = data.categories
        .where((c) => c.type == _type && !c.isArchived)
        .toList();
    if (_categoryId == null && cats.isNotEmpty && _type != 'transfer') {
      _categoryId = cats.first.id;
    }

    final isFuture = _date.isAfter(DateTime.now());

    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.of(context).viewInsets.bottom),
      child: DraggableScrollableSheet(
        expand: false,
        initialChildSize: 0.92,
        minChildSize: 0.5,
        maxChildSize: 0.95,
        builder: (context, scrollController) => SingleChildScrollView(
          controller: scrollController,
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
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
              const SizedBox(height: 12),
              _typeSelector(tt, theme),
              const SizedBox(height: 12),
              _amountDisplay(theme, symbol),
              const SizedBox(height: 4),
              if (isFuture)
                Padding(
                  padding: const EdgeInsets.only(bottom: 4),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(Icons.info_outline,
                          size: 14, color: theme.colorScheme.tertiary),
                      const SizedBox(width: 4),
                      Flexible(
                          child: Text(tt.t('future_hint'),
                              textAlign: TextAlign.center,
                              style: theme.textTheme.bodySmall?.copyWith(
                                  color: theme.colorScheme.tertiary))),
                    ],
                  ),
                ),
              _keypad(theme),
              const SizedBox(height: 12),
              if (_type == 'transfer') ...[
                _accountPicker(
                  tt.t('from_account'),
                  _accountId,
                  (v) => setState(() => _accountId = v),
                  activeAccounts,
                  theme,
                ),
                const SizedBox(height: 10),
                _accountPicker(
                  tt.t('to_account'),
                  _toAccountId,
                  (v) => setState(() => _toAccountId = v),
                  activeAccounts,
                  theme,
                ),
              ] else ...[
                _categoryGrid(tt, theme, cats),
                const SizedBox(height: 10),
                _accountPicker(tt.t('account'), _accountId,
                    (v) => setState(() => _accountId = v), activeAccounts, theme),
              ],
              const SizedBox(height: 10),
              if (_type == 'expense')
                Row(children: [
                  Expanded(
                      child: _choice(tt.t('essential'), _isEssential,
                          const Color(0xFF2E9E5B), () {
                    setState(() => _isEssential = true);
                  })),
                  const SizedBox(width: 10),
                  Expanded(
                      child: _choice(tt.t('not_essential'), !_isEssential,
                          const Color(0xFFF2A33C), () {
                    setState(() => _isEssential = false);
                  })),
                ]),
              const SizedBox(height: 10),
              InkWell(
                borderRadius: BorderRadius.circular(14),
                onTap: _pickDate,
                child: Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: theme.colorScheme.outlineVariant),
                  ),
                  child: Row(children: [
                    Icon(Icons.calendar_today_outlined,
                        size: 18, color: theme.colorScheme.primary),
                    const SizedBox(width: 10),
                    Text(tt.t('date'),
                        style: theme.textTheme.bodyMedium
                            ?.copyWith(color: theme.colorScheme.outline)),
                    const Spacer(),
                    Text(
                      Format.fullDate(_date, ar: tt.isAr),
                      style: theme.textTheme.titleSmall
                          ?.copyWith(fontWeight: FontWeight.w700),
                    ),
                  ]),
                ),
              ),
              const SizedBox(height: 10),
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
              const SizedBox(height: 14),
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
      ),
    );
  }

  Widget _typeSelector(AppText tt, ThemeData theme) {
    final options = [
      ('expense', tt.t('expense'), const Color(0xFFE05252)),
      ('income', tt.t('income'), const Color(0xFF2E9E5B)),
      ('transfer', tt.t('transfer'), theme.colorScheme.tertiary),
    ];
    return Row(
      children: options
          .map((o) => Expanded(
                child: Padding(
                  padding: EdgeInsets.only(
                      right: o.$1 == 'expense' ? 0 : 6,
                      left: o.$1 == 'transfer' ? 0 : 6),
                  child: _choice(o.$2, _type == o.$1, o.$3, () {
                    setState(() {
                      _type = o.$1;
                      _categoryId = null;
                    });
                  }),
                ),
              ))
          .toList(),
    );
  }

  Widget _choice(String label, bool selected, Color color, VoidCallback onTap) {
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

  Widget _amountDisplay(ThemeData theme, String symbol) {
    final display =
        _amountStr.isEmpty ? '0' : (_amountStr.endsWith('.') ? '${_amountStr}00' : _amountStr);
    final cents = Format.parseCents(display) ?? 0;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Column(children: [
        FittedBox(
          fit: BoxFit.scaleDown,
          child: Text(
            Format.money(cents, symbol: symbol),
            style: theme.textTheme.displaySmall
                ?.copyWith(fontWeight: FontWeight.w800),
          ),
        ),
      ]),
    );
  }

  Widget _keypad(ThemeData theme) {
    final keys = [
      ['1', '2', '3'],
      ['4', '5', '6'],
      ['7', '8', '9'],
      ['.', '0', '<'],
    ];
    return Column(
      children: keys
          .map((row) => Row(
                children: row
                    .map((k) => Expanded(
                          child: Padding(
                            padding: const EdgeInsets.all(4),
                            child: Material(
                              color: theme.colorScheme.surfaceContainerHighest
                                  .withOpacity(0.45),
                              borderRadius: BorderRadius.circular(14),
                              child: InkWell(
                                borderRadius: BorderRadius.circular(14),
                                onTap: () => _key(k),
                                child: SizedBox(
                                  height: 52,
                                  child: Center(
                                    child: k == '<'
                                        ? const Icon(Icons.backspace_outlined)
                                        : Text(k,
                                            style: theme.textTheme.titleLarge
                                                ?.copyWith(
                                                    fontWeight:
                                                        FontWeight.w700)),
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ))
                    .toList(),
              ))
          .toList(),
    );
  }

  Widget _categoryGrid(AppText tt, ThemeData theme, List<AppCategory> cats) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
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
            final label = c.nameKey != null ? tt.t(c.nameKey!) : c.name;
            return InkWell(
              borderRadius: BorderRadius.circular(12),
              onTap: () => setState(() => _categoryId = c.id),
              child: Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                decoration: BoxDecoration(
                  color: selected ? color.withOpacity(0.18) : Colors.transparent,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                      color: selected ? color : theme.colorScheme.outlineVariant,
                      width: selected ? 1.6 : 1),
                ),
                child: Row(mainAxisSize: MainAxisSize.min, children: [
                  Icon(iconOf(c.icon), size: 16, color: color),
                  const SizedBox(width: 6),
                  Text(label,
                      style: theme.textTheme.bodyMedium
                          ?.copyWith(fontWeight: FontWeight.w600)),
                ]),
              ),
            );
          }).toList(),
        ),
      ],
    );
  }

  Widget _accountPicker(String label, int? value, ValueChanged<int?> onChanged,
      List<Account> accounts, ThemeData theme) {
    if (accounts.isEmpty) return const SizedBox.shrink();
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: theme.colorScheme.outlineVariant),
      ),
      child: DropdownButtonHideUnderline(
        child: DropdownButton<int?>(
          value: value,
          isExpanded: true,
          hint: Text(label),
          items: accounts
              .map((a) => DropdownMenuItem<int?>(
                    value: a.id,
                    child: Text(a.name,
                        style: theme.textTheme.bodyMedium
                            ?.copyWith(fontWeight: FontWeight.w600)),
                  ))
              .toList(),
          onChanged: onChanged,
        ),
      ),
    );
  }
}
