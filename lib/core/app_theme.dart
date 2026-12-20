import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

/// ثيم التطبيق — Material 3 بهوية خضراء مزرقة هادئة تناسب الماليات.
///
/// الخط: Cairo (google_fonts) مع سقوط آمن إلى خط النظام عند غياب الشبكة
/// في أول تشغيل — لا انهيار أبداً.
class AppTheme {
  static const Color seed = Color(0xFF0E8074);
  static const Color incomeColor = Color(0xFF2E9E5B);
  static const Color expenseColor = Color(0xFFE05252);
  static const Color warnColor = Color(0xFFE8A13C);
  static const Color dangerColor = Color(0xFFE05C5C);
  static const Color okColor = Color(0xFF2E9E5B);

  /// ألوان عتبات الميزانية الموحدة:
  /// أخضر <70%، أصفر 70–90%، برتقالي 90–100%، أحمر >100%.
  static Color budgetColor(double ratio) {
    if (ratio > 1.0) return dangerColor;
    if (ratio >= 0.9) return const Color(0xFFE8722C);
    if (ratio >= 0.7) return warnColor;
    return okColor;
  }

  static TextTheme _font(TextTheme base) {
    try {
      return GoogleFonts.cairoTextTheme(base);
    } catch (_) {
      return base;
    }
  }

  static ThemeData light() {
    final scheme =
        ColorScheme.fromSeed(seedColor: seed, brightness: Brightness.light);
    final base = ThemeData(useMaterial3: true, colorScheme: scheme);
    return base.copyWith(
      textTheme: _font(base.textTheme),
      scaffoldBackgroundColor: const Color(0xFFF6F8F8),
    );
  }

  static ThemeData dark() {
    final scheme =
        ColorScheme.fromSeed(seedColor: seed, brightness: Brightness.dark);
    final base = ThemeData(useMaterial3: true, colorScheme: scheme);
    return base.copyWith(
      textTheme: _font(base.textTheme),
      scaffoldBackgroundColor: const Color(0xFF101413),
    );
  }
}
