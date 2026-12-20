import 'package:flutter/material.dart';

import '../core/app_theme.dart';
import '../core/format.dart';
import '../l10n/app_text.dart';
import '../models/transaction.dart';
import 'common.dart';

/// بلاطة عرض عملية واحدة في القوائم.
class TransactionTile extends StatelessWidget {
  final AppTransaction tx;
  final String? categoryName;
  final String categoryIcon;
  final int categoryColor;
  final String? accountName;
  final String symbol;
  final VoidCallback? onTap;

  const TransactionTile({
    super.key,
    required this.tx,
    required this.categoryName,
    required this.categoryIcon,
    required this.categoryColor,
    required this.accountName,
    required this.symbol,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final tt = AppText.of(context);
    final theme = Theme.of(context);

    final isIncome = tx.type == 'income';
    final isTransfer = tx.type == 'transfer';
    final color = isIncome
        ? AppTheme.incomeColor
        : isTransfer
            ? theme.colorScheme.tertiary
            : AppTheme.expenseColor;
    final sign = isIncome ? '+' : isTransfer ? '⇄' : '-';

    final title = isTransfer
        ? tt.t('transfer_between')
        : (categoryName ?? tt.t('expense'));
    final icon = isTransfer ? 'account_balance' : categoryIcon;
    final iconColor = isTransfer ? theme.colorScheme.tertiary.value : categoryColor;

    return ListTile(
      onTap: onTap,
      contentPadding: const EdgeInsets.symmetric(horizontal: 4),
      leading: CategoryAvatar(icon: icon, colorValue: iconColor),
      title: Text(
        title,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: theme.textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w600),
      ),
      subtitle: Text(
        _subtitle(tt),
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: theme.textTheme.bodySmall?.copyWith(color: theme.colorScheme.outline),
      ),
      trailing: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          Text(
            '$sign${Format.money(tx.amountCents, symbol: symbol)}',
            style: theme.textTheme.titleSmall
                ?.copyWith(color: color, fontWeight: FontWeight.w800),
          ),
          if (!isTransfer && !isIncome && !tx.isEssential)
            Container(
              margin: const EdgeInsets.only(top: 3),
              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1),
              decoration: BoxDecoration(
                color: const Color(0xFFF2A33C).withOpacity(0.15),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Text(tt.t('not_essential'),
                  style: const TextStyle(
                      fontSize: 9,
                      color: Color(0xFFB57A17),
                      fontWeight: FontWeight.w700)),
            ),
        ],
      ),
    );
  }

  String _subtitle(AppText tt) {
    final dateStr = Format.relativeDay(tx.date, ar: tt.isAr);
    final acc = accountName ?? '';
    final note = tx.note ?? '';
    final parts = [
      if (note.isNotEmpty) note,
      dateStr,
      if (acc.isNotEmpty) acc,
    ];
    return parts.join(' • ');
  }
}
