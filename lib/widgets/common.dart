import 'package:flutter/material.dart';

import '../core/category_presets.dart';
import '../core/format.dart';
import '../l10n/app_text.dart';

/// عنوان قسم مع مساحة وخط فاصل خفيف.
class SectionHeader extends StatelessWidget {
  final String title;
  final String? actionLabel;
  final VoidCallback? onAction;

  const SectionHeader({super.key, required this.title, this.actionLabel, this.onAction});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.only(top: 20, bottom: 8),
      child: Row(
        children: [
          Expanded(
            child: Text(title,
                style: theme.textTheme.titleMedium
                    ?.copyWith(fontWeight: FontWeight.w700)),
          ),
          if (actionLabel != null)
            TextButton(onPressed: onAction, child: Text(actionLabel!)),
        ],
      ),
    );
  }
}

/// حالة فارغة لطيفة مع أيقونة وزر إجراء.
class EmptyState extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  final String? actionLabel;
  final VoidCallback? onAction;

  const EmptyState({
    super.key,
    required this.icon,
    required this.title,
    required this.subtitle,
    this.actionLabel,
    this.onAction,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: theme.colorScheme.primaryContainer.withOpacity(0.35),
                shape: BoxShape.circle,
              ),
              child: Icon(icon, size: 44, color: theme.colorScheme.primary),
            ),
            const SizedBox(height: 16),
            Text(title,
                style: theme.textTheme.titleMedium
                    ?.copyWith(fontWeight: FontWeight.w700),
                textAlign: TextAlign.center),
            const SizedBox(height: 6),
            Text(subtitle,
                style: theme.textTheme.bodyMedium
                    ?.copyWith(color: theme.colorScheme.outline),
                textAlign: TextAlign.center),
            if (actionLabel != null) ...[
              const SizedBox(height: 16),
              FilledButton.icon(
                onPressed: onAction,
                icon: const Icon(Icons.add),
                label: Text(actionLabel!),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

/// دائرة الفئة الملونة مع الأيقونة.
class CategoryAvatar extends StatelessWidget {
  final String icon;
  final int colorValue;
  final double size;

  const CategoryAvatar(
      {super.key, required this.icon, required this.colorValue, this.size = 42});

  @override
  Widget build(BuildContext context) {
    final color = Color(colorValue);
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: color.withOpacity(0.16),
        shape: BoxShape.circle,
      ),
      child: Icon(iconOf(icon), color: color, size: size * 0.5),
    );
  }
}

/// بطاقة إحصائية صغيرة.
class StatCard extends StatelessWidget {
  final String label;
  final String value;
  final IconData icon;
  final Color color;

  const StatCard({
    super.key,
    required this.label,
    required this.value,
    required this.icon,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: theme.colorScheme.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: theme.colorScheme.outlineVariant.withOpacity(0.5)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(children: [
            Icon(icon, size: 16, color: color),
            const SizedBox(width: 6),
            Expanded(
              child: Text(label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.bodySmall
                      ?.copyWith(color: theme.colorScheme.outline)),
            ),
          ]),
          const SizedBox(height: 8),
          FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(value,
                style: theme.textTheme.titleMedium
                    ?.copyWith(fontWeight: FontWeight.w800, color: color)),
          ),
        ],
      ),
    );
  }
}

/// شريط تقدم الميزانية بلون العتبة الموحدة.
class BudgetBar extends StatelessWidget {
  final int spentCents;
  final int limitCents;
  final double height;
  final Color? colorOverride;

  const BudgetBar({
    super.key,
    required this.spentCents,
    required this.limitCents,
    this.height = 10,
    this.colorOverride,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    if (limitCents <= 0) {
      return const SizedBox.shrink();
    }
    final ratio = spentCents / limitCents;
    final color = colorOverride ?? _thresholdColor(ratio);
    return ClipRRect(
      borderRadius: BorderRadius.circular(height / 2),
      child: SizedBox(
        height: height,
        child: Stack(children: [
          Container(
              color: theme.colorScheme.surfaceContainerHighest.withOpacity(0.6)),
          FractionallySizedBox(
            widthFactor: ratio.clamp(0.0, 1.0),
            child: Container(color: color),
          ),
        ]),
      ),
    );
  }

  Color _thresholdColor(double ratio) {
    if (ratio > 1.0) return const Color(0xFFE05C5C);
    if (ratio >= 0.9) return const Color(0xFFE8722C);
    if (ratio >= 0.7) return const Color(0xFFE8A13C);
    return const Color(0xFF2E9E5B);
  }
}

/// منتقي الشهر بأسهم تنعكس تلقائياً مع اتجاه الواجهة.
class MonthSelector extends StatelessWidget {
  final int year;
  final int month;
  final ValueChanged<DateTime> onChanged;

  const MonthSelector(
      {super.key, required this.year, required this.month, required this.onChanged});

  void _shift(int delta) {
    final d = DateTime(year, month + delta);
    onChanged(d);
  }

  @override
  Widget build(BuildContext context) {
    final tt = AppText.of(context);
    final theme = Theme.of(context);
    final isRtl = Directionality.of(context) == TextDirection.rtl;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
      decoration: BoxDecoration(
        color: theme.colorScheme.surface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: theme.colorScheme.outlineVariant.withOpacity(0.5)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          IconButton(
            onPressed: () => _shift(isRtl ? 1 : -1),
            icon: Icon(isRtl ? Icons.chevron_right : Icons.chevron_left),
            tooltip: tt.t('back'),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 8),
            child: Text(
              Format.monthYear(year, month, ar: tt.isAr),
              style: theme.textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w700),
            ),
          ),
          IconButton(
            onPressed: () => _shift(isRtl ? -1 : 1),
            icon: Icon(isRtl ? Icons.chevron_left : Icons.chevron_right),
            tooltip: tt.t('next'),
          ),
        ],
      ),
    );
  }
}

/// حوار تأكيد موحّد.
Future<bool> confirmDialog(
  BuildContext context, {
  required String title,
  required String message,
  String? confirmLabel,
  bool destructive = true,
}) async {
  final tt = AppText.of(context);
  final result = await showDialog<bool>(
    context: context,
    builder: (ctx) => AlertDialog(
      title: Text(title),
      content: Text(message),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(ctx, false),
          child: Text(tt.t('cancel')),
        ),
        FilledButton(
          style: destructive
              ? FilledButton.styleFrom(
                  backgroundColor: Theme.of(ctx).colorScheme.error)
              : null,
          onPressed: () => Navigator.pop(ctx, true),
          child: Text(confirmLabel ?? tt.t('confirm')),
        ),
      ],
    ),
  );
  return result ?? false;
}

/// Snackbar نجاح موحّد.
void showAppSnack(BuildContext context, String message, {String? undoLabel, VoidCallback? onUndo}) {
  ScaffoldMessenger.of(context).clearSnackBars();
  ScaffoldMessenger.of(context).showSnackBar(
    SnackBar(
      content: Text(message),
      behavior: SnackBarBehavior.floating,
      action: (undoLabel != null && onUndo != null)
          ? SnackBarAction(label: undoLabel, onPressed: onUndo)
          : null,
    ),
  );
}
