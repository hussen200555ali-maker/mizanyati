/// تنسيقات الأرقام والتواريخ — عربية أولاً مع دعم الإنجليزية.
///
/// المبالغ تُعرض دائماً بأرقام لاتينية (أوضح قراءة مالية) وفواصل آلاف،
/// والتواريخ بأسماء أشهر عربية/إنجليزية مضمّنة (بلا اعتماديات خارجية).
class Format {
  static const List<String> arMonths = [
    'يناير', 'فبراير', 'مارس', 'أبريل', 'مايو', 'يونيو',
    'يوليو', 'أغسطس', 'سبتمبر', 'أكتوبر', 'نوفمبر', 'ديسمبر',
  ];
  static const List<String> enMonths = [
    'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
    'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec',
  ];
  static const List<String> arWeekdays = [
    'الاثنين', 'الثلاثاء', 'الأربعاء', 'الخميس', 'الجمعة', 'السبت', 'الأحد',
  ];
  static const List<String> enWeekdays = [
    'Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun',
  ];

  static String monthName(int month, {bool ar = true}) {
    final i = (month - 1) % 12;
    return ar ? arMonths[i] : enMonths[i];
  }

  static String monthYear(int year, int month, {bool ar = true}) =>
      '${monthName(month, ar: ar)} $year';

  /// مبلغ بالسنت ← نص بخانتين عشريتين وفواصل آلاف (حساب صحيح بالأعداد الصحيحة).
  static String money(int cents, {String symbol = ''}) {
    final negative = cents < 0;
    final abs = cents.abs();
    final units = abs ~/ 100;
    final frac = (abs % 100).toString().padLeft(2, '0');
    final s = '${_group(units)}.$frac';
    final withSym = symbol.isEmpty ? s : '$s $symbol';
    return negative ? '-$withSym' : withSym;
  }

  /// نسخة مختصرة للأرقام الكبيرة داخل الرسوم البيانية (1.2k).
  static String moneyCompact(int cents, {String symbol = ''}) {
    final units = (cents.abs() / 100).round();
    String v;
    if (units >= 1000000) {
      v = '${(units / 1000000).toStringAsFixed(1)}M';
    } else if (units >= 1000) {
      v = '${(units / 1000).toStringAsFixed(1)}k';
    } else {
      v = units.toString();
    }
    final sym = symbol.isEmpty ? '' : ' $symbol';
    return cents < 0 ? '-$v$sym' : '$v$sym';
  }

  static String _group(int n) {
    if (n < 1000) return n.toString();
    final s = n.toString();
    final sb = StringBuffer();
    for (var i = 0; i < s.length; i++) {
      final posFromEnd = s.length - i;
      if (i > 0 && posFromEnd % 3 == 0) sb.write(',');
      sb.write(s[i]);
    }
    return sb.toString();
  }

  /// "12 ديسمبر" — بدون سنة.
  static String dayMonth(DateTime d, {bool ar = true}) =>
      '${d.day} ${monthName(d.month, ar: ar)}';

  /// "12 ديسمبر 2025".
  static String fullDate(DateTime d, {bool ar = true}) =>
      '${d.day} ${monthName(d.month, ar: ar)} ${d.year}';

  /// "اليوم" / "أمس" / اسم اليوم + التاريخ.
  static String relativeDay(DateTime d, {required bool ar}) {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final that = DateTime(d.year, d.month, d.day);
    final diff = today.difference(that).inDays;
    if (diff == 0) return ar ? 'اليوم' : 'Today';
    if (diff == 1) return ar ? 'أمس' : 'Yesterday';
    if (diff > 1 && diff < 7) {
      final wd = ar
          ? arWeekdays[d.weekday - 1]
          : enWeekdays[d.weekday - 1];
      return '$wd ${d.day} ${monthName(d.month, ar: ar)}';
    }
    return fullDate(d, ar: ar);
  }

  static String percent(double ratio) =>
      '${(ratio * 100).toStringAsFixed(0)}%';

  /// تحويل نص مستخدم (مثل "123.45") إلى سنتات — null عند الخطأ.
  static int? parseCents(String input) {
    final s = input.trim().replaceAll(',', '');
    if (s.isEmpty) return null;
    final v = double.tryParse(s);
    if (v == null || v <= 0) return null;
    return (v * 100).round();
  }
}
