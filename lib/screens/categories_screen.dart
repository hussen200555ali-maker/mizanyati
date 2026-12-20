import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../core/category_presets.dart';
import '../l10n/app_text.dart';
import '../models/category.dart';
import '../providers/app_data.dart';
import '../widgets/common.dart';

/// شاشة إدارة الفئات: تبويبا مصروف/دخل، إضافة فئة مخصصة،
/// تعديل، وحذف مع منع حذف الفئات المستخدمة في عمليات.
class CategoriesScreen extends StatefulWidget {
  const CategoriesScreen({super.key});

  @override
  State<CategoriesScreen> createState() => _CategoriesScreenState();
}

class _CategoriesScreenState extends State<CategoriesScreen>
    with SingleTickerProviderStateMixin {
  late final TabController _tab =
      TabController(length: 2, vsync: this, initialIndex: 0);

  @override
  void dispose() {
    _tab.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final tt = AppText.of(context);
    final theme = Theme.of(context);
    final data = context.watch<AppData>();

    return Scaffold(
      appBar: AppBar(
        title: Text(tt.t('categories_title'),
            style: theme.textTheme.titleLarge
                ?.copyWith(fontWeight: FontWeight.w800)),
        bottom: TabBar(
          controller: _tab,
          tabs: [
            Tab(text: tt.t('expense_tab'));
            Tab(text: tt.t('income_tab'));
          ],
        ),
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => CategorySheet.open(
            context, _tab.index == 0 ? 'expense' : 'income'),
        icon: const Icon(Icons.add),
        label: Text(tt.t('add_category')),
      ),
      body: TabBarView(
        controller: _tab,
        children: [
          _list(context, tt, theme, data, 'expense'),
          _list(context, tt, theme, data, 'income'),
        ],
      ),
    );
  }

  Widget _list(BuildContext context, AppText tt, ThemeData theme,
      AppData data, String type) {
    final cats = data.categories
        .where((c) => c.type == type && !c.isArchived)
        .toList();
    if (cats.isEmpty) {
      return EmptyState(
        icon: Icons.category_outlined,
        title: tt.t('no_data'),
        subtitle: tt.t('add_category'),
        actionLabel: tt.t('add_category'),
        onAction: () => CategorySheet.open(context, type),
      );
    }
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 96),
      children: [
        Padding(
          padding: const EdgeInsets.only(bottom: 8),
          child: Text(
            tt.t('categories_count').replaceAll(
                '{n}', cats.length.toString()),
            style: theme.textTheme.bodySmall
                ?.copyWith(color: theme.colorScheme.outline),
          ),
        ),
        for (final c in cats)
          Card(
            margin: const EdgeInsets.only(bottom: 6),
            child: ListTile(
              leading: CategoryAvatar(
                  icon: c.icon, colorValue: c.colorValue),
              title: Text(
                c.nameKey != null ? tt.t(c.nameKey!) : c.name,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: theme.textTheme.titleSmall
                    ?.copyWith(fontWeight: FontWeight.w700),
              ),
              trailing: Row(mainAxisSize: MainAxisSize.min, children: [
                if (c.isCustom)
                  IconButton(
                    icon: Icon(Icons.edit_outlined,
                        size: 20, color: theme.colorScheme.primary),
                    tooltip: tt.t('edit'),
                    onPressed: () =>
                        CategorySheet.open(context, type, existing: c),
                  ),
                if (c.isCustom)
                  IconButton(
                    icon: Icon(Icons.delete_outline,
                        size: 20, color: theme.colorScheme.error),
                    tooltip: tt.t('delete'),
                    onPressed: () async {
                      final ok = await confirmDialog(
                        context,
                        title: tt.t('delete'),
                        message: c.name,
                        confirmLabel: tt.t('delete'),
                      );
                      if (!ok || !context.mounted) return;
                      final deleted =
                          await context.read<AppData>().deleteCategory(c.id);
                      if (!context.mounted) return;
                      if (!deleted) {
                        showAppSnack(context, tt.t('delete_category_used'));
                      }
                    },
                  ),
              ]),
            ),
          ),
      ],
    );
  }
}

/// نموذج إضافة/تعديل فئة مخصصة: اسم + أيقونة + لون.
class CategorySheet extends StatefulWidget {
  final String type;
  final AppCategory? existing;

  const CategorySheet({super.key, required this.type, this.existing});

  static Future<void> open(BuildContext context, String type,
      {AppCategory? existing}) {
    return showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(28))),
      builder: (_) =>
          CategorySheet(type: type, existing: existing),
    );
  }

  @override
  State<CategorySheet> createState() => _CategorySheetState();
}

class _CategorySheetState extends State<CategorySheet> {
  final _nameCtrl = TextEditingController();
  late String _icon;
  late int _color;

  static const List<String> _iconChoices = [
    'restaurant', 'local_cafe', 'fastfood', 'shopping_cart',
    'shopping_bag', 'directions_bus', 'directions_car', 'local_taxi',
    'local_gas_station', 'flight', 'receipt_long', 'bolt',
    'water_drop', 'wifi', 'phone_iphone', 'favorite',
    'medical_services', 'medication', 'sports_esports', 'movie',
    'music_note', 'celebration', 'school', 'menu_book',
    'checkroom', 'home', 'chair', 'card_giftcard',
    'volunteer_activism', 'person', 'spa', 'fitness_center',
    'pets', 'payments', 'work', 'redeem', 'trending_up',
    'savings', 'diamond', 'category',
  ];

  @override
  void initState() {
    super.initState();
    final e = widget.existing;
    _icon = e?.icon ?? 'category';
    _color = e?.colorValue ?? paletteColors.first;
    if (e != null) _nameCtrl.text = e.name;
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final tt = AppText.of(context);
    final name = _nameCtrl.text.trim();
    if (name.isEmpty) {
      showAppSnack(context, tt.t('category_name'));
      return;
    }
    final category = AppCategory(
      id: widget.existing?.id ?? 0,
      name: name,
      nameKey: null,
      icon: _icon,
      colorValue: _color,
      type: widget.type,
      isCustom: true,
      isArchived: false,
      sortOrder: widget.existing?.sortOrder ?? 999,
      createdAt: widget.existing?.createdAt ?? DateTime.now(),
    );
    final data = context.read<AppData>();
    if (widget.existing != null) {
      await data.updateCategory(category);
    } else {
      await data.addCategory(category);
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
              tt.t('add_category'),
              textAlign: TextAlign.center,
              style: theme.textTheme.titleLarge
                  ?.copyWith(fontWeight: FontWeight.w800),
            ),
            const SizedBox(height: 14),
            TextField(
              controller: _nameCtrl,
              autofocus: widget.existing == null,
              decoration: InputDecoration(
                labelText: tt.t('category_name'),
                border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(14)),
                contentPadding:
                    const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
              ),
            ),
            const SizedBox(height: 14),
            Text(tt.t('choose_icon'),
                style: theme.textTheme.bodySmall
                    ?.copyWith(color: theme.colorScheme.outline)),
            const SizedBox(height: 8),
            SizedBox(
              height: 190,
              child: GridView.count(
                crossAxisCount: 6,
                mainAxisSpacing: 8,
                crossAxisSpacing: 8,
                children: _iconChoices.map((name) {
                  final selected = _icon == name;
                  return InkWell(
                    borderRadius: BorderRadius.circular(12),
                    onTap: () => setState(() => _icon = name),
                    child: Container(
                      decoration: BoxDecoration(
                        color: selected
                            ? Color(_color).withOpacity(0.18)
                            : theme.colorScheme.surfaceContainerHighest
                                .withOpacity(0.4),
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(
                            color: selected
                                ? Color(_color)
                                : Colors.transparent,
                            width: 1.6),
                      ),
                      child:
                          Icon(iconOf(name), color: Color(_color), size: 22),
                    ),
                  );
                }).toList(),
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
