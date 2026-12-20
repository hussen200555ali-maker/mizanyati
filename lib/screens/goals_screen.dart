import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../core/category_presets.dart';
import '../core/format.dart';
import '../l10n/app_text.dart';
import '../models/goal.dart';
import '../providers/app_data.dart';
import '../providers/settings_provider.dart';
import '../widgets/common.dart';

/// شاشة الأهداف: تقدم واضح، توفير سريع، وحساب «كم يلزم شهرياً».
class GoalsScreen extends StatelessWidget {
  const GoalsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final tt = AppText.of(context);
    final theme = Theme.of(context);
    final data = context.watch<AppData>();
    final symbol = context.watch<SettingsProvider>().currencySymbol;

    final active = data.goals.where((g) => !g.isCompleted).toList();
    final completed = data.goals.where((g) => g.isCompleted).toList();

    return Scaffold(
      appBar: AppBar(
        title: Text(tt.t('goals_title'),
            style: theme.textTheme.titleLarge
                ?.copyWith(fontWeight: FontWeight.w800)),
      ),
      body: data.goals.isEmpty
          ? EmptyState(
              icon: Icons.flag_outlined,
              title: tt.t('no_goals'),
              subtitle: tt.t('no_goals_hint'),
              actionLabel: tt.t('add_goal'),
              onAction: () => _openGoalForm(context),
            )
          : ListView(
              padding: const EdgeInsets.fromLTRB(16, 4, 16, 96),
              children: [
                ...active.map((g) => _goalCard(context, tt, theme, data, g, symbol)),
                if (completed.isNotEmpty) ...[
                  SectionHeader(title: tt.t('goal_completed_list')),
                  ...completed.map(
                      (g) => _goalCard(context, tt, theme, data, g, symbol, done: true)),
                ],
              ],
            ),
    );
  }

  Widget _goalCard(BuildContext context, AppText tt, ThemeData theme,
      AppData data, Goal g, String symbol, {bool done = false}) {
    final progress = data.goalProgress(g);
    final saved = data.savedCentsFor(g.id);
    final color = Color(g.colorValue);
    final remaining = g.targetCents - saved;
    final required = data.monthlyRequiredFor(g);

    String? deadlineLabel;
    if (g.targetDate != null) {
      final days = g.targetDate!.difference(DateTime.now()).inDays;
      deadlineLabel = days < 0
          ? tt.t('overdue')
          : tt.t('days_left').replaceAll('{n}', '$days');
    }

    return Card(
      margin: const EdgeInsets.only(bottom: 10),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(children: [
              CategoryAvatar(icon: g.icon, colorValue: g.colorValue, size: 40),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(g.name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.titleMedium
                            ?.copyWith(fontWeight: FontWeight.w800)),
                    if (deadlineLabel != null)
                      Text(
                        '$deadlineLabel • ${Format.dayMonth(g.targetDate!, ar: tt.isAr)}',
                        style: theme.textTheme.bodySmall
                            ?.copyWith(color: theme.colorScheme.outline),
                      ),
                  ],
                ),
              ),
              if (done)
                Icon(Icons.check_circle, color: color)
              else
                PopupMenuButton<String>(
                  onSelected: (v) async {
                    if (v == 'edit') {
                      _openGoalForm(context, existing: g);
                    } else if (v == 'delete') {
                      final ok = await confirmDialog(context,
                          title: tt.t('delete'),
                          message: tt.t('delete_goal_q'),
                          confirmLabel: tt.t('delete'));
                      if (ok) await data.deleteGoal(g.id);
                    }
                  },
                  itemBuilder: (_) => [
                    PopupMenuItem(value: 'edit', child: Text(tt.t('edit'))),
                    PopupMenuItem(value: 'delete', child: Text(tt.t('delete'))),
                  ],
                ),
            ]),
            const SizedBox(height: 12),
            Row(children: [
              Expanded(
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(5),
                  child: SizedBox(
                    height: 10,
                    child: Stack(children: [
                      Container(
                          color: theme
                              .colorScheme.surfaceContainerHighest
                              .withOpacity(0.6)),
                      FractionallySizedBox(
                        widthFactor: progress,
                        child: Container(color: color),
                      ),
                    ]),
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Text('${Format.percent(progress)}',
                  style: theme.textTheme.titleSmall
                      ?.copyWith(color: color, fontWeight: FontWeight.w800)),
            ]),
            const SizedBox(height: 8),
            Text(
              '${tt.t('saved_amount')}: ${Format.money(saved, symbol: symbol)} / ${Format.money(g.targetCents, symbol: symbol)}',
              style: theme.textTheme.bodySmall
                  ?.copyWith(color: theme.colorScheme.outline),
            ),
            if (!done) ...[
              if (remaining > 0) ...[
                if (required != null)
                  Padding(
                    padding: const EdgeInsets.only(top: 4),
                    child: Text(
                      tt.t('monthly_needed').replaceAll(
                          '{x}', Format.money(required, symbol: symbol)),
                      style: theme.textTheme.bodySmall?.copyWith(
                          color: theme.colorScheme.primary,
                          fontWeight: FontWeight.w600),
                    ),
                  ),
                const SizedBox(height: 8),
                SizedBox(
                  width: double.infinity,
                  child: FilledButton.tonalIcon(
                    onPressed: () => _openContributionSheet(context, g),
                    icon: const Icon(Icons.savings_outlined, size: 18),
                    label: Text(tt.t('add_saving')),
                  ),
                ),
              ] else ...[
                const SizedBox(height: 6),
                SizedBox(
                  width: double.infinity,
                  child: FilledButton.icon(
                    style: FilledButton.styleFrom(backgroundColor: color),
                    onPressed: () async {
                      await data.updateGoal(
                          g.copyWith(isCompleted: true));
                      if (!context.mounted) return;
                      showAppSnack(context, tt.t('goal_completed'));
                    },
                    icon: const Icon(Icons.emoji_events_outlined, size: 18),
                    label: Text(tt.t('done')),
                  ),
                ),
              ],
            ],
          ],
        ),
      ),
    );
  }

  static Future<void> _openGoalForm(BuildContext context, {Goal? existing}) {
    return showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(28))),
      builder: (_) => _GoalFormSheet(existing: existing),
    );
  }

  static Future<void> _openContributionSheet(BuildContext context, Goal goal) {
    return showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(28))),
      builder: (_) => _ContributionSheet(goal: goal),
    );
  }
}

/// نموذج إنشاء/تعديل هدف.
class _GoalFormSheet extends StatefulWidget {
  final Goal? existing;
  const _GoalFormSheet({this.existing});

  @override
  State<_GoalFormSheet> createState() => _GoalFormSheetState();
}

class _GoalFormSheetState extends State<_GoalFormSheet> {
  final _nameCtrl = TextEditingController();
  final _amountCtrl = TextEditingController();
  DateTime? _targetDate;
  String _icon = 'flag';
  int _colorValue = paletteColors[4];

  @override
  void initState() {
    super.initState();
    final e = widget.existing;
    if (e != null) {
      _nameCtrl.text = e.name;
      _amountCtrl.text = (e.targetCents / 100).toStringAsFixed(2);
      _targetDate = e.targetDate;
      _icon = e.icon;
      _colorValue = e.colorValue;
    }
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _amountCtrl.dispose();
    super.dispose();
  }

  Future<void> _pickDate() async {
    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: _targetDate ?? DateTime(now.year, now.month + 3, now.day),
      firstDate: now,
      lastDate: DateTime(now.year + 10),
    );
    if (picked != null) setState(() => _targetDate = picked);
  }

  Future<void> _save() async {
    final tt = AppText.of(context);
    final data = context.read<AppData>();
    final name = _nameCtrl.text.trim();
    final cents = Format.parseCents(_amountCtrl.text);
    if (name.isEmpty || cents == null || cents <= 0) {
      showAppSnack(context, tt.t('invalid_amount'));
      return;
    }
    final existing = widget.existing;
    if (existing != null) {
      await data.updateGoal(Goal(
        id: existing.id,
        name: name,
        targetCents: cents,
        targetDate: _targetDate,
        icon: _icon,
        colorValue: _colorValue,
        note: existing.note,
        isCompleted: existing.isCompleted,
        createdAt: existing.createdAt,
      ));
    } else {
      await data.addGoal(Goal(
        id: 0,
        name: name,
        targetCents: cents,
        targetDate: _targetDate,
        icon: _icon,
        colorValue: _colorValue,
        note: null,
        isCompleted: false,
        createdAt: DateTime.now(),
      ));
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
          left: 20, right: 20, top: 16,
          bottom: MediaQuery.of(context).viewInsets.bottom + 24),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(tt.t('add_goal'),
              textAlign: TextAlign.center,
              style: theme.textTheme.titleMedium
                  ?.copyWith(fontWeight: FontWeight.w800)),
          const SizedBox(height: 16),
          TextField(
            controller: _nameCtrl,
            decoration: InputDecoration(
                labelText: tt.t('goal_name'),
                border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(14))),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _amountCtrl,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            decoration: InputDecoration(
                labelText: tt.t('target_amount'),
                border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(14))),
          ),
          const SizedBox(height: 12),
          InkWell(
            borderRadius: BorderRadius.circular(14),
            onTap: _pickDate,
            child: Container(
              padding:
                  const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: theme.colorScheme.outlineVariant),
              ),
              child: Row(children: [
                Icon(Icons.event_outlined,
                    size: 18, color: theme.colorScheme.primary),
                const SizedBox(width: 8),
                Text(tt.t('target_date'),
                    style: theme.textTheme.bodyMedium
                        ?.copyWith(color: theme.colorScheme.outline)),
                const Spacer(),
                Text(
                  _targetDate == null
                      ? tt.t('no_date')
                      : Format.fullDate(_targetDate!, ar: tt.isAr),
                  style: theme.textTheme.titleSmall
                      ?.copyWith(fontWeight: FontWeight.w700),
                ),
              ]),
            ),
          ),
          const SizedBox(height: 14),
          Text(tt.t('icon'), style: theme.textTheme.bodySmall),
          const SizedBox(height: 6),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: ['flag', 'car_repair', 'airplanemode_active', 'diamond',
                    'directions_run', 'home', 'school', 'savings']
                .map((k) => _iconChoice(k, theme))
                .toList(),
          ),
          const SizedBox(height: 12),
          Text(tt.t('color'), style: theme.textTheme.bodySmall),
          const SizedBox(height: 6),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: paletteColors
                .map((c) => _colorChoice(c, theme))
                .toList(),
          ),
          const SizedBox(height: 16),
          FilledButton(
            onPressed: _save,
            style: FilledButton.styleFrom(
                padding: const EdgeInsets.symmetric(vertical: 13)),
            child: Text(tt.t('save'),
                style: const TextStyle(fontWeight: FontWeight.w800)),
          ),
        ],
      ),
    );
  }

  Widget _iconChoice(String k, ThemeData theme) {
    final selected = _icon == k;
    return InkWell(
      borderRadius: BorderRadius.circular(12),
      onTap: () => setState(() => _icon = k),
      child: Container(
        padding: const EdgeInsets.all(8),
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: selected
              ? theme.colorScheme.primary.withOpacity(0.15)
              : Colors.transparent,
          border: Border.all(
              color: selected
                  ? theme.colorScheme.primary
                  : theme.colorScheme.outlineVariant),
        ),
        child: Icon(iconOf(k), size: 20, color: theme.colorScheme.primary),
      ),
    );
  }

  Widget _colorChoice(int c, ThemeData theme) {
    final selected = _colorValue == c;
    return InkWell(
      borderRadius: BorderRadius.circular(12),
      onTap: () => setState(() => _colorValue = c),
      child: Container(
        width: 34,
        height: 34,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: Color(c),
          border: Border.all(
              color: selected ? theme.colorScheme.onSurface : Colors.transparent,
              width: 3),
        ),
        child: selected
            ? const Icon(Icons.check, color: Colors.white, size: 18)
            : null,
      ),
    );
  }
}

/// نموذج إضافة توفير لهدف.
class _ContributionSheet extends StatefulWidget {
  final Goal goal;
  const _ContributionSheet({required this.goal});

  @override
  State<_ContributionSheet> createState() => _ContributionSheetState();
}

class _ContributionSheetState extends State<_ContributionSheet> {
  final _amountCtrl = TextEditingController();

  @override
  void dispose() {
    _amountCtrl.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final tt = AppText.of(context);
    final data = context.read<AppData>();
    final cents = Format.parseCents(_amountCtrl.text);
    if (cents == null || cents <= 0) {
      showAppSnack(context, tt.t('invalid_amount'));
      return;
    }
    final justCompleted = await data.addContribution(widget.goal, cents, null);
    if (!mounted) return;
    Navigator.pop(context);
    showAppSnack(
        context,
        justCompleted
            ? tt.t('goal_completed')
            : tt.t('saved'));
  }

  @override
  Widget build(BuildContext context) {
    final tt = AppText.of(context);
    final theme = Theme.of(context);
    return Padding(
      padding: EdgeInsets.only(
          left: 20, right: 20, top: 16,
          bottom: MediaQuery.of(context).viewInsets.bottom + 24),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text('${tt.t('add_saving')} — ${widget.goal.name}',
              textAlign: TextAlign.center,
              style: theme.textTheme.titleMedium
                  ?.copyWith(fontWeight: FontWeight.w800)),
          const SizedBox(height: 16),
          TextField(
            controller: _amountCtrl,
            autofocus: true,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            textAlign: TextAlign.center,
            style: const TextStyle(fontSize: 26, fontWeight: FontWeight.w800),
            decoration: InputDecoration(
                border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(14)),
                hintText: tt.t('enter_amount')),
          ),
          const SizedBox(height: 14),
          FilledButton(
            onPressed: _save,
            style: FilledButton.styleFrom(
                padding: const EdgeInsets.symmetric(vertical: 13)),
            child: Text(tt.t('save'),
                style: const TextStyle(fontWeight: FontWeight.w800)),
          ),
        ],
      ),
    );
  }
}
