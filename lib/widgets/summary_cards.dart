import 'package:flutter/material.dart';

import '../core/format.dart';
import '../l10n/app_text.dart';
import '../models/goal.dart';
import '../providers/app_data.dart';
import 'common.dart';

/// البطاقة البطلة في الرئيسية: المتبقي بخط كبير + دخل/مصروف + شريط الميزانية.
class HeroSummaryCard extends StatelessWidget {
  final MonthStats stats;
  final String symbol;
  final String monthLabel;

  const HeroSummaryCard({
    super.key,
    required this.stats,
    required this.symbol,
    required this.monthLabel,
  });

  @override
  Widget build(BuildContext context) {
    final tt = AppText.of(context);
    final positive = stats.remainingCents >= 0;
    final hasBudget = stats.budgetTotalCents != null;
    final ratio = hasBudget && stats.budgetTotalCents! > 0
        ? stats.expenseCents / stats.budgetTotalCents!
        : 0.0;

    return Container(
      padding: const EdgeInsets.all(22),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topRight,
          end: Alignment.bottomLeft,
          colors: positive
              ? [const Color(0xFF0E8074), const Color(0xFF0A5C54)]
              : [const Color(0xFF9E3D3D), const Color(0xFF7A2E2E)],
        ),
        borderRadius: BorderRadius.circular(24),
        boxShadow: [
          BoxShadow(
            color: (positive ? const Color(0xFF0E8074) : const Color(0xFF9E3D3D))
                .withOpacity(0.35),
            blurRadius: 18,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(children: [
            Expanded(
              child: Text(
                tt.t('remaining_of').replaceAll('{m}', monthLabel),
                style: TextStyle(color: Colors.white.withOpacity(0.85), fontSize: 13),
              ),
            ),
            _StatusPill(ratio: ratio, hasBudget: hasBudget),
          ]),
          const SizedBox(height: 6),
          FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              Format.money(stats.remainingCents, symbol: symbol),
              style: const TextStyle(
                color: Colors.white,
                fontSize: 38,
                fontWeight: FontWeight.w800,
                height: 1.1,
              ),
            ),
          ),
          const SizedBox(height: 16),
          Row(children: [
            Expanded(
                child: _HeroChip(
              label: tt.t('income_month'),
              value: Format.money(stats.incomeCents, symbol: symbol),
              icon: Icons.south_west,
              color: const Color(0xFF7FDCA1),
            )),
            const SizedBox(width: 10),
            Expanded(
                child: _HeroChip(
              label: tt.t('expense_month'),
              value: Format.money(stats.expenseCents, symbol: symbol),
              icon: Icons.north_east,
              color: const Color(0xFFFFB3B3),
            )),
          ]),
          if (hasBudget) ...[
            const SizedBox(height: 16),
            ClipRRect(
              borderRadius: BorderRadius.circular(5),
              child: SizedBox(
                height: 10,
                child: Stack(children: [
                  Container(color: Colors.white.withOpacity(0.2)),
                  FractionallySizedBox(
                    widthFactor: ratio.clamp(0.0, 1.0),
                    child: Container(color: Colors.white),
                  ),
                ]),
              ),
            ),
            const SizedBox(height: 6),
            Text(
              '${Format.money(stats.expenseCents, symbol: symbol)} ${tt.t('budget_of')} ${Format.money(stats.budgetTotalCents!, symbol: symbol)} (${Format.percent(ratio)})',
              style: TextStyle(color: Colors.white.withOpacity(0.85), fontSize: 12),
            ),
          ],
        ],
      ),
    );
  }
}

class _StatusPill extends StatelessWidget {
  final double ratio;
  final bool hasBudget;

  const _StatusPill({required this.ratio, required this.hasBudget});

  @override
  Widget build(BuildContext context) {
    final tt = AppText.of(context);
    if (!hasBudget) return const SizedBox.shrink();
    final (label, color) = ratio > 1.0
        ? (tt.t('over_budget'), const Color(0xFFFFD9D9))
        : ratio >= 0.9
            ? (tt.t('near_limit'), const Color(0xFFFFE8C7))
            : (tt.t('within_budget'), const Color(0xFFCDF3DD));
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration:
          BoxDecoration(color: color.withOpacity(0.25), borderRadius: BorderRadius.circular(20)),
      child: Text(label,
          style: TextStyle(color: color, fontSize: 11, fontWeight: FontWeight.w700)),
    );
  }
}

class _HeroChip extends StatelessWidget {
  final String label;
  final String value;
  final IconData icon;
  final Color color;

  const _HeroChip({
    required this.label,
    required this.value,
    required this.icon,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.12),
        borderRadius: BorderRadius.circular(14),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, color: color, size: 16),
          const SizedBox(width: 6),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(color: Colors.white.withOpacity(0.8), fontSize: 11)),
                FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(value,
                      maxLines: 1,
                      style: const TextStyle(
                          color: Colors.white, fontWeight: FontWeight.w700, fontSize: 14)),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// بطاقة هدف مصغّرة (الرئيسية).
class GoalMiniCard extends StatelessWidget {
  final Goal goal;
  final double progress;
  final int savedCents;
  final String symbol;

  const GoalMiniCard({
    super.key,
    required this.goal,
    required this.progress,
    required this.savedCents,
    required this.symbol,
  });

  @override
  Widget build(BuildContext context) {
    final tt = AppText.of(context);
    final theme = Theme.of(context);
    final color = Color(goal.colorValue);
    final remaining = goal.targetCents - savedCents;
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: theme.colorScheme.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: theme.colorScheme.outlineVariant.withOpacity(0.5)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(children: [
            CategoryAvatar(icon: goal.icon, colorValue: goal.colorValue, size: 34),
            const SizedBox(width: 8),
            Expanded(
              child: Text(goal.name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w700)),
            ),
            Text(Format.percent(progress),
                style: TextStyle(
                    color: color, fontWeight: FontWeight.w800, fontSize: 13)),
          ]),
          const SizedBox(height: 10),
          ClipRRect(
            borderRadius: BorderRadius.circular(4),
            child: SizedBox(
              height: 7,
              child: Stack(children: [
                Container(color: theme.colorScheme.surfaceContainerHighest.withOpacity(0.6)),
                FractionallySizedBox(
                  widthFactor: progress,
                  child: Container(color: color),
                ),
              ]),
            ),
          ),
          const SizedBox(height: 8),
          Text(
            '${Format.money(savedCents, symbol: symbol)} / ${Format.money(goal.targetCents, symbol: symbol)}',
            style: theme.textTheme.bodySmall?.copyWith(color: theme.colorScheme.outline),
          ),
          if (remaining > 0 && !goal.isCompleted)
            Text(
              '${tt.t('remaining_cat')}: ${Format.money(remaining, symbol: symbol)}',
              style: theme.textTheme.bodySmall?.copyWith(color: theme.colorScheme.outline),
            ),
        ],
      ),
    );
  }
}

/// صف إجراء سريع (الرئيسية).
class QuickAction extends StatelessWidget {
  final String label;
  final IconData icon;
  final Color color;
  final VoidCallback onTap;

  const QuickAction({
    super.key,
    required this.label,
    required this.icon,
    required this.color,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Expanded(
      child: Material(
        color: theme.colorScheme.surface,
        borderRadius: BorderRadius.circular(14),
        child: InkWell(
          borderRadius: BorderRadius.circular(14),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 12),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration:
                      BoxDecoration(color: color.withOpacity(0.14), shape: BoxShape.circle),
                  child: Icon(icon, color: color, size: 20),
                ),
                const SizedBox(height: 6),
                Text(label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    textAlign: TextAlign.center,
                    style: theme.textTheme.bodySmall?.copyWith(fontWeight: FontWeight.w600)),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// شريط دخل/مصروف صغير للرئيسية عند عدم وجود ميزانية.
class InfoLine extends StatelessWidget {
  final IconData icon;
  final String text;
  final Color color;

  const InfoLine({super.key, required this.icon, required this.text, required this.color});

  @override
  Widget build(BuildContext context) {
    return Row(children: [
      Icon(icon, size: 16, color: color),
      const SizedBox(width: 6),
      Expanded(child: Text(text, style: Theme.of(context).textTheme.bodySmall)),
    ]);
  }
}
