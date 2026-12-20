import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../core/format.dart';
import '../l10n/app_text.dart';
import '../models/income_source.dart';
import '../providers/app_data.dart';
import '../providers/settings_provider.dart';
import '../widgets/common.dart';
import 'transaction_sheet.dart';

/// شاشة مصادر الدخل المتوقعة (راتب، عمل حر...).
///
/// المصدر يمثل «المتوقع» — وعند الاستلام يُنشأ دخل فعلي في العمليات،
/// فقد يختلف المبلغ المستلم عن المتوقع.
class IncomeSourcesScreen extends StatelessWidget {
  const IncomeSourcesScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final tt = AppText.of(context);
    final theme = Theme.of(context);
    final data = context.watch<AppData>();
    final symbol = context.watch<SettingsProvider>().currencySymbol;

    return Scaffold(
      appBar: AppBar(
        title: Text(tt.t('income_sources'),
            style: theme.textTheme.titleLarge
                ?.copyWith(fontWeight: FontWeight.w800)),
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => SourceSheet.open(context),
        icon: const Icon(Icons.add),
        label: Text(tt.t('add')),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 4, 16, 96),
        children: [
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Row(children: [
                Icon(Icons.trending_up, color: const Color(0xFF2E9E5B)),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(tt.t('expected_monthly'),
                      style: theme.textTheme.titleSmall
                          ?.copyWith(fontWeight: FontWeight.w700)),
                ),
                Text(
                  Format.money(data.expectedMonthlyIncomeCents,
                      symbol: symbol),
                  style: theme.textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w800,
                      color: const Color(0xFF2E9E5B)),
                ),
              ]),
            ),
          ),
          const SizedBox(height: 4),
          if (data.incomeSources.isEmpty)
            EmptyState(
              icon: Icons.trending_up,
              title: tt.t('no_sources'),
              subtitle: tt.t('no_sources_hint'),
              actionLabel: tt.t('add'),
              onAction: () => SourceSheet.open(context),
            )
          else
            for (final s in data.incomeSources)
              _card(context, tt, theme, data, s, symbol),
        ],
      ),
    );
  }

  String _freqLabel(AppText tt, String f) => switch (f) {
        'weekly' => tt.t('freq_weekly'),
        'yearly' => tt.t('freq_yearly'),
        'once' => tt.t('freq_once'),
        _ => tt.t('freq_monthly'),
      };

  Widget _card(BuildContext context, AppText tt, ThemeData theme,
      AppData data, IncomeSource s, String symbol) {
    final acc = data.accountById(s.accountId);
    return Card(
      margin: const EdgeInsets.only(bottom: 8),
      child: Opacity(
        opacity: s.isActive ? 1 : 0.55,
        child: Column(
          children: [
            ListTile(
              leading: Container(
                width: 44,
                height: 44,
                decoration: const BoxDecoration(
                  color: Color(0x2E2E9E5B),
                  shape: BoxShape.circle,
                ),
                child: const Icon(Icons.payments_outlined,
                    color: Color(0xFF2E9E5B)),
              ),
              title: Row(children: [
                Expanded(
                  child: Text(s.name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.titleSmall
                          ?.copyWith(fontWeight: FontWeight.w700)),
                ),
                if (!s.isActive)
                  Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 8, vertical: 2),
                    decoration: BoxDecoration(
                      color: theme.colorScheme.outlineVariant
                          .withOpacity(0.5),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Text(tt.t('disabled'),
                        style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w700,
                            color: theme.colorScheme.outline)),
                  ),
                const SizedBox(width: 6),
                Text(
                  Format.money(s.amountCents, symbol: symbol),
                  style: theme.textTheme.titleSmall?.copyWith(
                      fontWeight: FontWeight.w800,
                      color: const Color(0xFF2E9E5B)),
                ),
              ]),
              subtitle: Text(
                [
                  _freqLabel(tt, s.frequency),
                  if (acc != null) acc.name,
                ].join(' • '),
                style: theme.textTheme.bodySmall
                    ?.copyWith(color: theme.colorScheme.outline),
              ),
              trailing: Switch(
                value: s.isActive,
                onChanged: (_) =>
                    context.read<AppData>().toggleSource(s),
              ),
            ),
            Row(mainAxisAlignment: MainAxisAlignment.end, children: [
              TextButton.icon(
                icon: const Icon(Icons.download_done_outlined, size: 18),
                label: Text(tt.t('mark_received')),
                onPressed: () => TransactionSheet.open(
                  context,
                  initialType: 'income',
                  initialAmountCents: s.amountCents,
                  initialNote: s.name,
                  initialAccountId: s.accountId,
                ),
              ),
              TextButton.icon(
                icon: const Icon(Icons.edit_outlined, size: 18),
                label: Text(tt.t('edit'));
                onPressed: () => SourceSheet.open(context, existing: s),
              ),
              IconButton(
                icon: Icon(Icons.delete_outline,
                    size: 20, color: theme.colorScheme.error),
                tooltip: tt.t('delete'),
                onPressed: () async {
                  final ok = await confirmDialog(
                    context,
                    title: tt.t('delete'),
                    message: s.name,
                    confirmLabel: tt.t('delete'),
                  );
                  if (ok && context.mounted) {
                    await context.read<AppData>().deleteSource(s.id);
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

/// نموذج إضافة/تعديل مصدر دخل.
class SourceSheet extends StatefulWidget {
  final IncomeSource? existing;

  const SourceSheet({super.key, this.existing});

  static Future<void> open(BuildContext context,
      {IncomeSource? existing}) {
    return showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(28))),
      builder: (_) => SourceSheet(existing: existing),
    );
  }

  @override
  State<SourceSheet> createState() => _SourceSheetState();
}

class _SourceSheetState extends State<SourceSheet> {
  final _nameCtrl = TextEditingController();
  final _amountCtrl = TextEditingController();
  final _noteCtrl = TextEditingController();
  late String _frequency;
  int? _accountId;

  @override
  void initState() {
    super.initState();
    final e = widget.existing;
    _frequency = e?.frequency ?? 'monthly';
    _accountId = e?.accountId;
    if (e != null) {
      _nameCtrl.text = e.name;
      _amountCtrl.text = (e.amountCents / 100).toStringAsFixed(2);
      _noteCtrl.text = e.note ?? '';
    }
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _amountCtrl.dispose();
    _noteCtrl.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final tt = AppText.of(context);
    final name = _nameCtrl.text.trim();
    final cents = Format.parseCents(_amountCtrl.text);
    if (name.isEmpty) {
      showAppSnack(context, tt.t('source_name'));
      return;
    }
    if (cents == null || cents <= 0) {
      showAppSnack(context, tt.t('invalid_amount'));
      return;
    }
    final source = IncomeSource(
      id: widget.existing?.id ?? 0,
      name: name,
      amountCents: cents,
      frequency: _frequency,
      accountId: _accountId,
      note: _noteCtrl.text.trim().isEmpty ? null : _noteCtrl.text.trim(),
      isActive: widget.existing?.isActive ?? true,
      createdAt: widget.existing?.createdAt ?? DateTime.now(),
    );
    final data = context.read<AppData>();
    if (widget.existing != null) {
      await data.updateSource(source);
    } else {
      await data.addSource(source);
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
              tt.t('income_sources'),
              textAlign: TextAlign.center,
              style: theme.textTheme.titleLarge
                  ?.copyWith(fontWeight: FontWeight.w800),
            ),
            const SizedBox(height: 14),
            TextField(
              controller: _nameCtrl,
              autofocus: widget.existing == null,
              decoration: InputDecoration(
                hintText: tt.t('source_name'),
                border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(14)),
                contentPadding:
                    const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
              ),
            ),
            const SizedBox(height: 12),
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
            Text(tt.t('frequency'),
                style: theme.textTheme.bodySmall
                    ?.copyWith(color: theme.colorScheme.outline)),
            const SizedBox(height: 8),
            Row(children: [
              for (final (f, label) in [
                ('monthly', tt.t('freq_monthly')),
                ('weekly', tt.t('freq_weekly')),
                ('yearly', tt.t('freq_yearly')),
                ('once', tt.t('freq_once')),
              ]) ...[
                Expanded(
                  child: InkWell(
                    borderRadius: BorderRadius.circular(12),
                    onTap: () => setState(() => _frequency = f),
                    child: Container(
                      padding: const EdgeInsets.symmetric(vertical: 10),
                      decoration: BoxDecoration(
                        color: _frequency == f
                            ? const Color(0xFF2E9E5B).withOpacity(0.14)
                            : Colors.transparent,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(
                            color: _frequency == f
                                ? const Color(0xFF2E9E5B)
                                : theme.colorScheme.outlineVariant,
                            width: _frequency == f ? 1.6 : 1),
                      ),
                      child: Text(label,
                          textAlign: TextAlign.center,
                          style: theme.textTheme.bodySmall?.copyWith(
                            fontWeight: FontWeight.w700,
                            color: _frequency == f
                                ? const Color(0xFF1F7A46)
                                : theme.colorScheme.outline,
                          )),
                    ),
                  ),
                ),
                if (f != 'once') const SizedBox(width: 8),
              ],
            ]),
            const SizedBox(height: 14),
            if (accounts.isNotEmpty)
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 14),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(14),
                  border:
                      Border.all(color: theme.colorScheme.outlineVariant),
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
                                      ?.copyWith(
                                          fontWeight: FontWeight.w600)),
                            ))
                        .toList(),
                    onChanged: (v) => setState(() => _accountId = v),
                  ),
                ),
              ),
            const SizedBox(height: 12),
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
}
