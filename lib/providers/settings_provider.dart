import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../core/currency_data.dart';

/// إعدادات التطبيق (لغة، عملة، ثيم، إتمام الترحيب) — تُحفظ فوراً.
class SettingsProvider extends ChangeNotifier {
  final SharedPreferences _prefs;
  SettingsProvider(this._prefs);

  String get languageCode => _prefs.getString('language') ?? 'ar';
  Locale get locale => Locale(languageCode);
  bool get isArabic => languageCode == 'ar';

  ThemeMode get themeMode {
    switch (_prefs.getString('theme') ?? 'system') {
      case 'light':
        return ThemeMode.light;
      case 'dark':
        return ThemeMode.dark;
      default:
        return ThemeMode.system;
    }
  }

  String get themeKey => _prefs.getString('theme') ?? 'system';

  bool get onboarded => _prefs.getBool('onboarded') ?? false;

  String get currencyCode => _prefs.getString('currency') ?? 'SAR';
  String get currencySymbol => CurrencyData.of(currencyCode).symbol;

  int? get incomeEstimateCents => _prefs.getInt('incomeEstimate');

  Future<void> setLanguage(String code) async {
    await _prefs.setString('language', code);
    notifyListeners();
  }

  Future<void> setTheme(String key) async {
    await _prefs.setString('theme', key);
    notifyListeners();
  }

  Future<void> setCurrency(String code) async {
    await _prefs.setString('currency', code);
    notifyListeners();
  }

  Future<void> setIncomeEstimate(int? cents) async {
    if (cents == null) {
      await _prefs.remove('incomeEstimate');
    } else {
      await _prefs.setInt('incomeEstimate', cents);
    }
    notifyListeners();
  }

  /// استدعاء واحد عند انتهاء Onboarding.
  Future<void> completeOnboarding() async {
    await _prefs.setBool('onboarded', true);
    notifyListeners();
  }
}
