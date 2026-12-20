import 'package:flutter_test/flutter_test.dart';
import 'package:mizanyati/core/format.dart';

void main() {
  group('Format.money — تجميع الآلاف وخانتان عشريتان', () {
    test('موجب بسيط', () {
      expect(Format.money(123456), '1,234.56');
    });
    test('بدون آلاف', () {
      expect(Format.money(50), '0.50');
    });
    test('صفر', () {
      expect(Format.money(0), '0.00');
    });
    test('سالب', () {
      expect(Format.money(-250000), '-2,500.00');
    });
    test('مع رمز العملة', () {
      expect(Format.money(100000, symbol: 'ر.س'), '1,000.00 ر.س');
    });
    test('مبالغ كبيرة', () {
      expect(Format.money(123456789), '1,234,567.89');
    });
  });

  group('Format.parseCents — من نص المستخدم إلى سنتات', () {
    test('عدد صحيح', () {
      expect(Format.parseCents('100'), 10000);
    });
    test('عشري', () {
      expect(Format.parseCents('12.34'), 1234);
    });
    test('فاصلة آلاف يدوية', () {
      expect(Format.parseCents('1,500.75'), 150075);
    });
    test('مسافات', () {
      expect(Format.parseCents(' 42.5 '), 4250);
    });
    test('تقريب نصف لأعلى', () {
      expect(Format.parseCents('0.005'), 1); // 0.5 سنت يُقرَّب
    });
    test('رفض الصفر', () {
      expect(Format.parseCents('0'), isNull);
    });
    test('رفض السالب', () {
      expect(Format.parseCents('-5'), isNull);
    });
    test('رفض النص غير الرقمي', () {
      expect(Format.parseCents('abc'), isNull);
      expect(Format.parseCents(''), isNull);
    });
  });

  group('Format.compact — أرقام مختصرة', () {
    test('آلاف', () {
      expect(Format.moneyCompact(250000), '2.5k');
    });
    test('ملايين', () {
      expect(Format.moneyCompact(150000000, symbol: r'$'), '1.5M $');
    });
    test('أقل من ألف', () {
      expect(Format.moneyCompact(99900), '999');
    });
  });

  group('Format.percent', () {
    test('يُعرض بدون كسور', () {
      expect(Format.percent(0.734), '73%');
    });
  });

  group('Format.relativeDay', () {
    final now = DateTime.now();

    test('اليوم', () {
      expect(Format.relativeDay(now, ar: true), 'اليوم');
      expect(Format.relativeDay(now, ar: false), 'Today');
    });

    test('أمس', () {
      expect(Format.relativeDay(now.subtract(const Duration(days: 1)), ar: true),
          'أمس');
    });

    test('خارج الأسبوع يعرض التاريخ الكامل', () {
      final d = now.subtract(const Duration(days: 10));
      expect(Format.relativeDay(d, ar: true), Format.fullDate(d, ar: true));
    });
  });
}
