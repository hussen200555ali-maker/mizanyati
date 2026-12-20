import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../core/category_presets.dart';
import '../core/format.dart';
import '../l10n/app_text.dart';
import '../models/account.dart';
import '../providers/app_data.dart';
import '../providers/settings_provider.dart';
import '../widgets/common.dart';

/// شاشة الحسابات والمحافظ: أرصدة محسوبة من العمليات، وإضافة/تعديل/حذف.
class AccountsScreen extends StatelessWidget {
  const AccountsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final tt = AppText.of(context);
    final theme = Theme.of(context);
    final data = context.watch<AppData>();
    final symbol = context.watch<SettingsProvider>().currencySymbol;

    final active = data.accounts.where((a) => !a.isArchived).toList();

    return Scaffold(
      appBar: AppBar(
        title: Text(tt.t('accounts_title'),
            style: theme.textTheme.titleLarge
                ?.copyWith(fontWeight: FontWeight.w800)),
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => AccountSheet.open(context),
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
                Icon(Icons.account_balance_wallet_outlined,
                    color: theme.colorScheme.primary),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(tt.t('total_balance'),
                      style: theme.textTheme.titleSmall
                          ?.copyWith(fontWeight: FontWeight.w700)),
                ),
                Text(
                  Format.money(data.totalBalanceCents, symbol: symbol),
                  style: theme.textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w800,
                      color: data.totalBalanceCents >= 0
                          ? const Color(0xFF2E9E5B)
                          : const Color(0xFFE05252)),
                ),
              ]),
            ),
          ),
          const SizedBox(height: 4),
          if (active.isEmpty)
            EmptyState(
              icon: Icons.account_balance_wallet_outlined,
              title: tt.t('no_accounts'),
              subtitle: tt.t('accounts_title'),
              actionLabel: tt.t('add'),
              onAction: () => AccountSheet.open(context),
            )
          else
            for (final a in active)
              _card(context, tt, theme, data, a, symbol),
        ],
      ),
    );
  }

  IconData _typeIcon(String type) => switch (type) {
        'bank' => Icons.account_balance,
        'wallet' => Icons.account_balance_wallet_outlined,
        'card' => Icons.credit_card,
        _ => Icons.payments_outlined,
      };

  Widget _card(BuildContext context, AppText tt, ThemeData theme,
      AppData data, Account a, String symbol) {
    final balance = data.balanceOf(a.id);
    return Card(
      margin: const EdgeInsets.only(bottom: 8),
      child: ListTile(
        leading: Container(
          width: 44,
          height: 44,
          decoration: BoxDecoration(
            color: Color(a.colorValue).withOpacity(0.16),
            shape: BoxShape.circle,
          ),
          child: Icon(_typeIcon(a.type), color: Color(a.colorValue)),
        ),
        title: Text(a.name,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: theme.textTheme.titleSmall
                ?.copyWith(fontWeight: FontWeight.w700)),
        subtitle: Text(tt.t(_typeKey(a.type)),
            style: theme.textTheme.bodySmall
                ?.copyWith(color: theme.colorScheme.outline)),
        trailing: Row(mainAxisSize: MainAxisSize.min, children: [
          Column(
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                Format.money(balance, symbol: symbol),
                style: theme.textTheme.titleSmall?.copyWith(
                  fontWeight: FontWeight.w800,
                  color: balance >= 0
                      ? const Color(0xFF2E9E5B)
                      : const Color(0xFFE05252),
                ),
              ),
              const SizedBox(height: 2),
              InkWell(
                onTap: () => AccountSheet.open(context, existing: a),
                child: Text(tt.t('edit'),
                    style: TextStyle(
                        fontSize: 12,
                        color: theme.colorScheme.primary,
                        fontWeight: FontWeight.w700)),
              ),
            ],
          ),
          const SizedBox(width: 4),
          IconButton(
            icon: Icon(Icons.delete_outline,
                size: 20, color: theme.colorScheme.error),
            tooltip: tt.t('delete'),
            onPressed: () async {
              final ok = await confirmDialog(
                context,
                title: tt.t('delete'),
                message: a.name,
                confirmLabel: tt.t('delete'),
              );
              if (!ok || !context.mounted) return;
              final deleted =
                  await context.read<AppData>().deleteAccount(a.id);
              if (!context.mounted) return;
              showAppSnack(
                  context,
                  deleted
                      ? tt.t('deleted')
                      : tt.t('delete_account_used'),
                  undoLabel: deleted ? tt.t('undo') : null,
                  onUndo: deleted
                      ? () => context.read<AppData>().addAccount(a)
                      : null,
              );
            },
          ),
        ]),
      ),
    );
  }

  String _typeKey(String type) => switch (type) {
        'bank' => 'type_bank',
        'wallet' => 'type_wallet',
        'card' => 'type_card',
        _ => 'type_cash',
      };
}

/// نموذج إضافة/تعديل حساب: اسم، نوع، رصيد ابتدائي، لون.
class AccountSheet extends StatefulWidget {
  final Account? existing;

  const AccountSheet({super.key, this.existing});

  static Future<void> open(BuildContext context, {Account? existing}) {
    return showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(28))),
      builder: (_) => AccountSheet(existing: existing),
    );
  }

  @override
  State<AccountSheet> createState() => _AccountSheetState();
}

class _AccountSheetState extends State<AccountSheet> {
  final _nameCtrl = TextEditingController();
  final _balanceCtrl = TextEditingController();
  late String _type;
  late int _color;

  @override
  void initState() {
    super.initState();
    final e = widget.existing;
    _type = e?.type ?? 'cash';
    _color = e?.colorValue ?? paletteColors.first;
    if (e != null) {
      _nameCtrl.text = e.name;
      _balanceCtrl.text =
          (e.initialBalanceCents / 100).toStringAsFixed(2);
    }
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _balanceCtrl.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final tt = AppText.of(context);
    final name = _nameCtrl.text.trim();
    if (name.isEmpty) {
      showAppSnack(context, tt.t('account_name'));
      return;
    }
    // الرصيد الابتدائي قد يكون صفراً أو سالباً (بطاقة ائتمان).
    final raw = _balanceCtrl.text.trim();
    int cents = 0;
    if (raw.isNotEmpty) {
      final v = double.tryParse(raw.replaceAll(',', ''));
      if (v != null) cents = (v * 100).round();
    }

    final account = Account(
      id: widget.existing?.id ?? 0,
      name: name,
      type: _type,
      initialBalanceCents: cents,
      colorValue: _color,
      icon: _type,
      isArchived: widget.existing?.isArchived ?? false,
      createdAt: widget.existing?.createdAt ?? DateTime.now(),
    );

    final data = context.read<AppData>();
    if (widget.existing != null) {
      await data.updateAccount(account);
    } else {
      await data.addAccount(account);
    }
    if (!mounted) return;
    Navigator.pop(context);
    showAppSnack(context, tt.t('saved'));
  }

  @override
  Widget build(BuildContext context) {
    final tt = AppText.of(context);
    final theme = Theme.of(context);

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
              tt.t('accounts_title'),
              textAlign: TextAlign.center,
              style: theme.textTheme.titleLarge
                  ?.copyWith(fontWeight: FontWeight.w800),
            ),
            const SizedBox(height: 14),
            TextField(
              controller: _nameCtrl,
              autofocus: widget.existing == null,
              decoration: InputDecoration(
                labelText: tt.t('account_name'),
                border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(14)),
                contentPadding:
                    const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
              ),
            ),
            const SizedBox(height: 14),
            Text(tt.t('account_type'),
                style: theme.textTheme.bodySmall
                    ?.copyWith(color: theme.colorScheme.outline)),
            const SizedBox(height: 8),
            Row(children: [
              for (final (t, label, icon) in [
                ('cash', tt.t('type_cash'), Icons.payments_outlined),
                ('bank', tt.t('type_bank'), Icons.account_balance),
                ('wallet', tt.t('type_wallet'),
                    Icons.account_balance_wallet_outlined),
                ('card', tt.t('type_card'), Icons.credit_card),
              ]) ...[
                Expanded(
                  child: InkWell(
                    borderRadius: BorderRadius.circular(12),
                    onTap: () => setState(() => _type = t),
                    child: Container(
                      padding: const EdgeInsets.symmetric(vertical: 10),
                      decoration: BoxDecoration(
                        color: _type == t
                            ? theme.colorScheme.primary.withOpacity(0.14)
                            : Colors.transparent,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(
                            color: _type == t
                                ? theme.colorScheme.primary
                                : theme.colorScheme.outlineVariant,
                            width: _type == t ? 1.6 : 1),
                      ),
                      child: Column(children: [
                        Icon(icon,
                            size: 20,
                            color: _type == t
                                ? theme.colorScheme.primary
                                : theme.colorScheme.outline),
                        const SizedBox(height: 4),
                        Text(label,
                            textAlign: TextAlign.center,
                            style: theme.textTheme.bodySmall?.copyWith(
                              fontWeight: FontWeight.w700,
                              color: _type == t
                                  ? theme.colorScheme.primary
                                  : theme.colorScheme.outline,
                            )),
                      ]),
                    ),
                  ),
                ),
                if (t != 'card') const SizedBox(width: 8),
              ],
            ]),
            const SizedBox(height: 14),
            TextField(
              controller: _balanceCtrl,
              keyboardType:
                  const TextInputType.numberWithOptions(decimal: true),
              decoration: InputDecoration(
                labelText: tt.t('initial_balance'),
                border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(14)),
                contentPadding:
                    const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
              ),
            ),
            const SizedBox(height: 14),
            Text(tt.t('choose_color'),
                style: theme.textTheme.bodySmall
                    ?.copyWith(color: theme.colorScheme.outline)),
            const SizedBox(height: 8),
            Wrap(
              spacing: 10,
              runSpacing: 10,
              children: paletteColors.map((c) {
                final selected = _color == c;
                return InkWell(
                  borderRadius: BorderRadius.circular(20),
                  onTap: () => setState(() => _color = c),
                  child: Container(
                    width: 38,
                    height: 38,
                    decoration: BoxDecoration(
                      color: Color(c),
                      shape: BoxShape.circle,
                      border: Border.all(
                        color: selected
                            ? theme.colorScheme.onSurface
                            : Colors.transparent,
                        width: 3,
                      ),
                    ),
                    child: selected
                        ? const Icon(Icons.check,
                            color: Colors.white, size: 18)
                        : null,
                  ),
                );
              }).toList(),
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
