import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../core/currency_data.dart';
import '../core/format.dart';
import '../l10n/app_text.dart';
import '../providers/app_data.dart';
import '../providers/settings_provider.dart';

/// شاشة الترحيب الأولى: لغة ← عملة ← دخل تقريبي ← جاهز.
class OnboardingScreen extends StatefulWidget {
  const OnboardingScreen({super.key});

  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends State<OnboardingScreen> {
  final PageController _pageController = PageController();
  final TextEditingController _incomeCtrl = TextEditingController();
  int _page = 0;

  @override
  void dispose() {
    _pageController.dispose();
    _incomeCtrl.dispose();
    super.dispose();
  }

  void _next() {
    if (_page < 3) {
      _pageController.nextPage(
          duration: const Duration(milliseconds: 300), curve: Curves.easeInOut);
    }
  }

  Future<void> _finish() async {
    final settings = context.read<SettingsProvider>();
    final data = context.read<AppData>();
    final cents = Format.parseCents(_incomeCtrl.text);
    await settings.setIncomeEstimate(cents);
    await data.seedInitialData();
    await settings.completeOnboarding();
  }

  @override
  Widget build(BuildContext context) {
    final tt = AppText.of(context);
    final theme = Theme.of(context);
    final settings = context.watch<SettingsProvider>();

    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            Expanded(
              child: PageView(
                controller: _pageController,
                physics: const NeverScrollableScrollPhysics(),
                onPageChanged: (i) => setState(() => _page = i),
                children: [
                  _welcomePage(tt, theme, settings),
                  _currencyPage(tt, theme, settings),
                  _incomePage(tt, theme),
                  _readyPage(tt, theme),
                ],
              ),
            ),
            _bottomBar(tt, theme),
          ],
        ),
      ),
    );
  }

  Widget _logo(ThemeData theme, {double size = 96}) => Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          gradient: const LinearGradient(
              begin: Alignment.topRight,
              end: Alignment.bottomLeft,
              colors: [Color(0xFF128C7E), Color(0xFF0A5C54)]),
          borderRadius: BorderRadius.circular(size * 0.3),
          boxShadow: [
            BoxShadow(
                color: const Color(0xFF0E8074).withOpacity(0.35),
                blurRadius: 24,
                offset: const Offset(0, 10)),
          ],
        ),
        child: Icon(Icons.savings_outlined,
            size: size * 0.5, color: Colors.white),
      );

  Widget _welcomePage(AppText tt, ThemeData theme, SettingsProvider settings) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 28),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Center(child: _logo(theme)),
          const SizedBox(height: 32),
          Text(tt.t('onboarding_welcome'),
              textAlign: TextAlign.center,
              style: theme.textTheme.headlineSmall
                  ?.copyWith(fontWeight: FontWeight.w800)),
          const SizedBox(height: 10),
          Text(tt.t('onboarding_welcome_sub'),
              textAlign: TextAlign.center,
              style: theme.textTheme.bodyMedium
                  ?.copyWith(color: theme.colorScheme.outline)),
          const SizedBox(height: 40),
          Text(tt.t('choose_language'),
              textAlign: TextAlign.center,
              style: theme.textTheme.titleSmall
                  ?.copyWith(fontWeight: FontWeight.w700)),
          const SizedBox(height: 12),
          Row(children: [
            _langChoice('ar', 'العربية', settings, theme),
            const SizedBox(width: 12),
            _langChoice('en', 'English', settings, theme),
          ]),
        ],
      ),
    );
  }

  Widget _langChoice(String code, String label, SettingsProvider settings, ThemeData theme) {
    final selected = settings.languageCode == code;
    return Expanded(
      child: InkWell(
        borderRadius: BorderRadius.circular(14),
        onTap: () => settings.setLanguage(code),
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 14),
          decoration: BoxDecoration(
            color: selected
                ? theme.colorScheme.primary
                : theme.colorScheme.surface,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
                color: selected
                    ? theme.colorScheme.primary
                    : theme.colorScheme.outlineVariant),
          ),
          child: Text(label,
              textAlign: TextAlign.center,
              style: TextStyle(
                fontWeight: FontWeight.w700,
                color: selected ? Colors.white : theme.colorScheme.onSurface,
              )),
        ),
      ),
    );
  }

  Widget _currencyPage(AppText tt, ThemeData theme, SettingsProvider settings) {
    return SingleChildScrollView(
      padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Icon(Icons.payments_outlined,
              size: 52, color: theme.colorScheme.primary),
          const SizedBox(height: 16),
          Text(tt.t('choose_currency'),
              textAlign: TextAlign.center,
              style: theme.textTheme.headlineSmall
                  ?.copyWith(fontWeight: FontWeight.w800)),
          const SizedBox(height: 24),
          ...CurrencyData.all.map((c) {
            final selected = settings.currencyCode == c.code;
            return Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: InkWell(
                borderRadius: BorderRadius.circular(14),
                onTap: () => settings.setCurrency(c.code),
                child: Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                  decoration: BoxDecoration(
                    color: selected
                        ? theme.colorScheme.primaryContainer.withOpacity(0.5)
                        : theme.colorScheme.surface,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(
                        color: selected
                            ? theme.colorScheme.primary
                            : theme.colorScheme.outlineVariant),
                  ),
                  child: Row(children: [
                    Text('${c.symbol}',
                        style: theme.textTheme.titleMedium
                            ?.copyWith(fontWeight: FontWeight.w800)),
                    const SizedBox(width: 12),
                    Expanded(
                        child: Text(settings.isArabic ? c.nameAr : c.nameEn)),
                    if (selected)
                      Icon(Icons.check_circle,
                          color: theme.colorScheme.primary, size: 20),
                  ]),
                ),
              ),
            );
          }),
        ],
      ),
    );
  }

  Widget _incomePage(AppText tt, ThemeData theme) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 28),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Icon(Icons.trending_up, size: 52, color: theme.colorScheme.primary),
          const SizedBox(height: 16),
          Text(tt.t('monthly_income_estimate'),
              textAlign: TextAlign.center,
              style: theme.textTheme.headlineSmall
                  ?.copyWith(fontWeight: FontWeight.w800)),
          const SizedBox(height: 8),
          Text(tt.t('income_estimate_hint'),
              textAlign: TextAlign.center,
              style: theme.textTheme.bodyMedium
                  ?.copyWith(color: theme.colorScheme.outline)),
          const SizedBox(height: 28),
          TextField(
            controller: _incomeCtrl,
            keyboardType:
                const TextInputType.numberWithOptions(decimal: true),
            textAlign: TextAlign.center,
            style: theme.textTheme.headlineSmall
                ?.copyWith(fontWeight: FontWeight.w800),
            decoration: InputDecoration(
              border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(14)),
              contentPadding: const EdgeInsets.symmetric(vertical: 14),
            ),
          ),
        ],
      ),
    );
  }

  Widget _readyPage(AppText tt, ThemeData theme) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 28),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.celebration_outlined,
              size: 64, color: theme.colorScheme.primary),
          const SizedBox(height: 20),
          Text(tt.t('almost_done'),
              textAlign: TextAlign.center,
              style: theme.textTheme.headlineSmall
                  ?.copyWith(fontWeight: FontWeight.w800)),
          const SizedBox(height: 10),
          Text(tt.t('almost_done_sub'),
              textAlign: TextAlign.center,
              style: theme.textTheme.bodyMedium
                  ?.copyWith(color: theme.colorScheme.outline)),
        ],
      ),
    );
  }

  Widget _bottomBar(AppText tt, ThemeData theme) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 8, 20, 16),
      child: Row(
        children: [
          if (_page > 0)
            TextButton(
              onPressed: () => _pageController.previousPage(
                  duration: const Duration(milliseconds: 300),
                  curve: Curves.easeInOut),
              child: Text(tt.t('back')),
            ),
          const Spacer(),
          Row(
            children: List.generate(
                4,
                (i) => AnimatedContainer(
                      duration: const Duration(milliseconds: 200),
                      margin: const EdgeInsets.symmetric(horizontal: 3),
                      width: i == _page ? 22 : 8,
                      height: 8,
                      decoration: BoxDecoration(
                        color: i == _page
                            ? theme.colorScheme.primary
                            : theme.colorScheme.outlineVariant,
                        borderRadius: BorderRadius.circular(4),
                      ),
                    )),
          ),
          const Spacer(),
          if (_page < 3)
            FilledButton(
              onPressed: _next,
              child: Text(tt.t('next')),
            )
          else
            FilledButton.icon(
              onPressed: _finish,
              icon: const Icon(Icons.rocket_launch_outlined),
              label: Text(tt.t('start')),
            ),
        ],
      ),
    );
  }
}
