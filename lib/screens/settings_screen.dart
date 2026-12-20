import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:share_plus/share_plus.dart';

import '../core/currency_data.dart';
import '../l10n/app_text.dart';
import '../providers/app_data.dart';
import '../providers/settings_provider.dart';
import '../widgets/common.dart';
import 'accounts_screen.dart';
import 'categories_screen.dart';
import 'income_sources_screen.dart';
import 'recurring_screen.dart';

/// شاشة الإعدادات: عام (لغة/عملة/ثيم) + إدارة (حسابات/فئات/دخل/متكررات)
/// + البيانات (نسخ احتياطي) + حول + منطقة الخطر.
class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final tt = AppText.of(context);
    final theme = Theme.of(context);
    final settings = context.watch<SettingsProvider>();

    return Scaffold(
      appBar: AppBar(
        title: Text(tt.t('settings'),
            style: theme.textTheme.titleLarge
                ?.copyWith(fontWeight: FontWeight.w800)),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 4, 16, 32),
        children: [
          // ───────────────── عام ─────────────────
          SectionHeader(title: tt.t('settings_general'));
          Card(
            child: Column(children: [
              ListTile(
                leading: const Icon(Icons.language),
                title: Text(tt.t('language'),
                    style: const TextStyle(fontWeight: FontWeight.w600)),
                trailing: Text(
                  settings.isArabic ? 'العربية' : 'English',
                  style: TextStyle(
                      color: theme.colorScheme.primary,
                      fontWeight: FontWeight.w700),
                ),
                onTap: () => _pickLanguage(context, settings),
              ),
              const Divider(height: 1, indent: 16, endIndent: 16),
              ListTile(
                leading: const Icon(Icons.attach_money),
                title: Text(tt.t('currency'),
                    style: const TextStyle(fontWeight: FontWeight.w600)),
                trailing: Text(
                  '${CurrencyData.of(settings.currencyCode).symbol} '
                  '(${settings.currencyCode})',
                  style: TextStyle(
                      color: theme.colorScheme.primary,
                      fontWeight: FontWeight.w700),
                ),
                onTap: () => _pickCurrency(context, settings, tt),
              ),
              const Divider(height: 1, indent: 16, endIndent: 16),
              ListTile(
                leading: const Icon(Icons.dark_mode_outlined),
                title: Text(tt.t('theme'),
                    style: const TextStyle(fontWeight: FontWeight.w600)),
                trailing: Text(
                  switch (settings.themeKey) {
                    'light' => tt.t('theme_light'),
                    'dark' => tt.t('theme_dark'),
                    _ => tt.t('theme_system'),
                  },
                  style: TextStyle(
                      color: theme.colorScheme.primary,
                      fontWeight: FontWeight.w700),
                ),
                onTap: () => _pickTheme(context, settings, tt),
              ),
            ]),
          ),

          // ───────────────── إدارة ─────────────────
          SectionHeader(title: tt.t('manage_categories'));
          Card(
            child: Column(children: [
              ListTile(
                leading: const Icon(Icons.category_outlined),
                title: Text(tt.t('categories_title'),
                    style: const TextStyle(fontWeight: FontWeight.w600)),
                trailing: const Icon(Icons.chevron_left),
                onTap: () => Navigator.push(
                    context,
                    MaterialPageRoute(
                        builder: (_) => const CategoriesScreen())),
              ),
              const Divider(height: 1, indent: 16, endIndent: 16),
              ListTile(
                leading: const Icon(Icons.account_balance_wallet_outlined),
                title: Text(tt.t('accounts_title'),
                    style: const TextStyle(fontWeight: FontWeight.w600)),
                trailing: const Icon(Icons.chevron_left),
                onTap: () => Navigator.push(
                    context,
                    MaterialPageRoute(
                        builder: (_) => const AccountsScreen())),
              ),
              const Divider(height: 1, indent: 16, endIndent: 16),
              ListTile(
                leading: const Icon(Icons.trending_up),
                title: Text(tt.t('income_sources'),
                    style: const TextStyle(fontWeight: FontWeight.w600)),
                trailing: const Icon(Icons.chevron_left),
                onTap: () => Navigator.push(
                    context,
                    MaterialPageRoute(
                        builder: (_) => const IncomeSourcesScreen())),
              ),
              const Divider(height: 1, indent: 16, endIndent: 16),
              ListTile(
                leading: const Icon(Icons.repeat),
                title: Text(tt.t('recurring_title'),
                    style: const TextStyle(fontWeight: FontWeight.w600)),
                trailing: const Icon(Icons.chevron_left),
                onTap: () => Navigator.push(
                    context,
                    MaterialPageRoute(
                        builder: (_) => const RecurringScreen())),
              ),
            ]),
          ),

          // ───────────────── البيانات ─────────────────
          SectionHeader(title: tt.t('data_section'));
          Card(
            child: Column(children: [
              ListTile(
                leading:
                    const Icon(Icons.upload_file_outlined),
                title: Text(tt.t('backup_export'),
                    style: const TextStyle(fontWeight: FontWeight.w600)),
                subtitle: Text(tt.t('backup_hint'),
                    style: theme.textTheme.bodySmall
                        ?.copyWith(color: theme.colorScheme.outline)),
                onTap: () => _exportBackup(context),
              ),
              const Divider(height: 1, indent: 16, endIndent: 16),
              ListTile(
                leading: const Icon(Icons.restore),
                title: Text(tt.t('backup_import'),
                    style: const TextStyle(fontWeight: FontWeight.w600)),
                onTap: () => _importBackup(context, tt),
              ),
            ]),
          ),

          // ───────────────── حول ─────────────────
          SectionHeader(title: tt.t('about'));
          Card(
            child: Column(children: [
              Padding(
                padding: const EdgeInsets.all(16),
                child: Column(children: [
                  Container(
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: theme.colorScheme.primaryContainer
                          .withOpacity(0.4),
                      shape: BoxShape.circle,
                    ),
                    child: Icon(Icons.savings_outlined,
                        size: 36, color: theme.colorScheme.primary),
                  ),
                  const SizedBox(height: 12),
                  Text(tt.t('about_body'),
                      textAlign: TextAlign.center,
                      style: theme.textTheme.bodyMedium),
                  const SizedBox(height: 8),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(Icons.lock_outline,
                          size: 14, color: theme.colorScheme.outline),
                      const SizedBox(width: 4),
                      Text(tt.t('privacy_note'),
                          style: theme.textTheme.bodySmall?.copyWith(
                              color: theme.colorScheme.outline,
                              fontWeight: FontWeight.w600)),
                    ],
                  ),
                ]),
              ),
              const Divider(height: 1, indent: 16, endIndent: 16),
              ListTile(
                dense: true,
                leading: const Icon(Icons.info_outline),
                title: Text(tt.t('version'),
                    style: const TextStyle(fontWeight: FontWeight.w600)),
                trailing: const Text('1.0.0'),
              ),
            ]),
          ),

          // ───────────────── منطقة الخطر ─────────────────
          SectionHeader(title: tt.t('danger_zone'));
          Card(
            color: theme.colorScheme.errorContainer.withOpacity(0.25),
            child: ListTile(
              leading: Icon(Icons.delete_forever_outlined,
                  color: theme.colorScheme.error),
              title: Text(tt.t('delete_all'),
                  style: TextStyle(
                      fontWeight: FontWeight.w700,
                      color: theme.colorScheme.error)),
              onTap: () => _confirmWipe(context, tt),
            ),
          ),
        ],
      ),
    );
  }

  // ───────────────────── اختيار اللغة ─────────────────────

  void _pickLanguage(BuildContext context, SettingsProvider settings) {
    final tt = AppText.of(context);
    showModalBottomSheet<void>(
      context: context,
      shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
      builder: (ctx) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Padding(
              padding: const EdgeInsets.all(16),
              child: Text(tt.t('language'),
                  style: Theme.of(ctx)
                      .textTheme
                      .titleMedium
                      ?.copyWith(fontWeight: FontWeight.w800)),
            ),
            ListTile(
              leading: const Text('🇸🇦', style: TextStyle(fontSize: 22)),
              title: const Text('العربية',
                  style: TextStyle(fontWeight: FontWeight.w600)),
              trailing: settings.isArabic
                  ? const Icon(Icons.check_circle,
                      color: Color(0xFF2E9E5B))
                  : null,
              onTap: () {
                settings.setLanguage('ar');
                Navigator.pop(ctx);
              },
            ),
            ListTile(
              leading: const Text('🇬🇧', style: TextStyle(fontSize: 22)),
              title: const Text('English',
                  style: TextStyle(fontWeight: FontWeight.w600)),
              trailing: !settings.isArabic
                  ? const Icon(Icons.check_circle,
                      color: Color(0xFF2E9E5B))
                  : null,
              onTap: () {
                settings.setLanguage('en');
                Navigator.pop(ctx);
              },
            ),
            const SizedBox(height: 8),
          ],
        ),
      ),
    );
  }

  // ───────────────────── اختيار العملة ─────────────────────

  void _pickCurrency(
      BuildContext context, SettingsProvider settings, AppText tt) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
      builder: (ctx) => DraggableScrollableSheet(
        expand: false,
        initialChildSize: 0.7,
        maxChildSize: 0.9,
        builder: (ctx2, controller) => ListView(
          controller: controller,
          children: [
            Padding(
              padding: const EdgeInsets.all(16),
              child: Text(tt.t('currency'),
                  style: Theme.of(ctx2)
                      .textTheme
                      .titleMedium
                      ?.copyWith(fontWeight: FontWeight.w800)),
            ),
            for (final c in CurrencyData.all)
              ListTile(
                leading: SizedBox(
                  width: 52,
                  child: Text(c.symbol,
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                          fontSize: 16, fontWeight: FontWeight.w800)),
                ),
                title: Text(tt.isAr ? c.nameAr : c.nameEn,
                    style: const TextStyle(fontWeight: FontWeight.w600)),
                subtitle: Text(c.code),
                trailing: settings.currencyCode == c.code
                    ? const Icon(Icons.check_circle,
                        color: Color(0xFF2E9E5B))
                    : null,
                onTap: () async {
                  await settings.setCurrency(c.code);
                  Navigator.pop(ctx2);
                  if (!context.mounted) return;
                  showAppSnack(context, tt.t('currency_changed'));
                },
              ),
            const SizedBox(height: 16),
          ],
        ),
      ),
    );
  }

  // ───────────────────── اختيار الثيم ─────────────────────

  void _pickTheme(
      BuildContext context, SettingsProvider settings, AppText tt) {
    showModalBottomSheet<void>(
      context: context,
      shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
      builder: (ctx) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Padding(
              padding: const EdgeInsets.all(16),
              child: Text(tt.t('theme'),
                  style: Theme.of(ctx)
                      .textTheme
                      .titleMedium
                      ?.copyWith(fontWeight: FontWeight.w800)),
            ),
            for (final (key, label, icon) in [
              ('system', tt.t('theme_system'), Icons.brightness_auto_outlined),
              ('light', tt.t('theme_light'), Icons.light_mode_outlined),
              ('dark', tt.t('theme_dark'), Icons.dark_mode_outlined),
            ])
              ListTile(
                leading: Icon(icon),
                title: Text(label,
                    style: const TextStyle(fontWeight: FontWeight.w600)),
                trailing: settings.themeKey == key
                    ? const Icon(Icons.check_circle,
                        color: Color(0xFF2E9E5B))
                    : null,
                onTap: () {
                  settings.setTheme(key);
                  Navigator.pop(ctx);
                },
              ),
            const SizedBox(height: 8),
          ],
        ),
      ),
    );
  }

  // ───────────────────── النسخ الاحتياطي ─────────────────────

  Future<void> _exportBackup(BuildContext context) async {
    final tt = AppText.of(context);
    final data = context.read<AppData>();
    try {
      final path = await data.exportBackup();
      if (!context.mounted) return;
      showAppSnack(context, tt.t('backup_done'));
      await Share.shareXFiles(
        [XFile(path)],
        subject: 'Mizanyati backup',
        text: tt.t('backup_hint'),
      );
    } catch (_) {
      if (!context.mounted) return;
      showAppSnack(context, tt.t('error'));
    }
  }

  Future<void> _importBackup(BuildContext context, AppText tt) async {
    final res = await FilePicker.platform.pickFiles(
      type: FileType.custom,
      allowedExtensions: ['json'],
      allowCompression: false,
    );
    final file = res?.files.single;
    if (file == null || file.path == null) return;
    if (!File(file.path!).existsSync()) return;

    final ok = await confirmDialog(
      context,
      title: tt.t('backup_import'),
      message: tt.t('import_confirm'),
      confirmLabel: tt.t('confirm'),
      destructive: false,
    );
    if (!ok) return;

    final data = context.read<AppData>();
    final imported = await data.importBackup(file.path!);
    if (!context.mounted) return;
    showAppSnack(
        context, imported ? tt.t('backup_imported') : tt.t('backup_invalid'));
  }

  // ───────────────────── حذف كل البيانات ─────────────────────

  Future<void> _confirmWipe(BuildContext context, AppText tt) async {
    final ok = await confirmDialog(
      context,
      title: tt.t('delete_all'),
      message: tt.t('delete_all_q'),
      confirmLabel: tt.t('delete'),
    );
    if (!ok) return;

    // تأكيد إضافي بكتابة كلمة «حذف».
    final controller = TextEditingController();
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(tt.t('delete_all'));
        content: TextField(
          controller: controller,
          autofocus: true,
          decoration: InputDecoration(hintText: tt.t('type_delete')),
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: Text(tt.t('cancel'))),
          FilledButton(
            style: FilledButton.styleFrom(
                backgroundColor: Theme.of(ctx).colorScheme.error),
            onPressed: () =>
                Navigator.pop(ctx, controller.text.trim() == tt.t('type_delete')),
            child: Text(tt.t('delete')),
          ),
        ],
      ),
    );
    if (confirmed != true) return;
    if (!context.mounted) return;

    await context.read<AppData>().wipeAll();
    if (!context.mounted) return;
    showAppSnack(context, tt.t('deleted'));
  }
}
