import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:provider/provider.dart';

import 'core/app_theme.dart';
import 'l10n/app_text.dart';
import 'providers/settings_provider.dart';
import 'screens/home_shell.dart';
import 'screens/onboarding_screen.dart';

/// جذر التطبيق: ثيم، لغة، اتجاه، وشاشة البداية (ترحيب أو رئيسية).
class MizanyatiApp extends StatelessWidget {
  const MizanyatiApp({super.key});

  @override
  Widget build(BuildContext context) {
    final settings = context.watch<SettingsProvider>();
    return MaterialApp(
      onGenerateTitle: (context) => AppText.of(context).t('app_name'),
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light(),
      darkTheme: AppTheme.dark(),
      themeMode: settings.themeMode,
      locale: settings.locale,
      supportedLocales: const [Locale('ar'), Locale('en')],
      localizationsDelegates: const [
        AppText.delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      home: settings.onboarded
          ? const HomeShell()
          : const OnboardingScreen(),
    );
  }
}
