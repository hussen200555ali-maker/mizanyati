import 'package:flutter_test/flutter_test.dart';
import 'package:mizanyati/models/recurring.dart';

void main() {
  group('addMonthsClamped — تثبيت يوم الشهر عند الأطراف', () {
    test('31 يناير + شهر = 28 فبراير (سنة غير كبيسة)', () {
      final r = addMonthsClamped(DateTime(2025, 1, 31), 1, DateTime(2025, 1, 31));
      expect(r, DateTime(2025, 2, 28));
    });

    test('31 يناير + شهرين = 31 مارس (العودة إلى اليوم الأصلي)', () {
      final r = addMonthsClamped(DateTime(2025, 1, 31), 2, DateTime(2025, 1, 31));
      expect(r, DateTime(2025, 3, 31));
    });

    test('سنة كبيسة: 31 يناير + شهر = 29 فبراير', () {
      final r = addMonthsClamped(DateTime(2024, 1, 31), 1, DateTime(2024, 1, 31));
      expect(r, DateTime(2024, 2, 29));
    });

    test('15 يناير + شهر = 15 فبراير (حالة عادية)', () {
      final r = addMonthsClamped(DateTime(2025, 1, 15), 1, DateTime(2025, 1, 15));
      expect(r, DateTime(2025, 2, 15));
    });
  });

  group('monthsBetween', () {
    test('نفس الشهر = صفر', () {
      expect(monthsBetween(DateTime(2025, 3, 10), DateTime(2025, 3, 25)), 0);
    });
    test('عبور سنة', () {
      expect(monthsBetween(DateTime(2024, 11, 1), DateTime(2025, 2, 1)), 3);
    });
  });

  group('Recurring.step — بلا انجراف في أيام نهاية الشهر', () {
    Recurring monthly({
      required DateTime start,
      int interval = 1,
      String frequency = 'monthly',
    }) =>
        Recurring(
          id: 1,
          type: 'expense',
          amountCents: 10000,
          categoryId: 1,
          accountId: 1,
          frequency: frequency,
          intervalN: interval,
          startDate: start,
          endDate: null,
          nextDate: start,
          autoRecord: false,
          isActive: true,
          note: null,
          createdAt: start,
        );

    test('شهري من 31 يناير: فبراير 28 ثم مارس 31', () {
      final r = monthly(start: DateTime(2025, 1, 31));
      final feb = r.step(DateTime(2025, 1, 31));
      expect(feb, DateTime(2025, 2, 28));
      final mar = r.step(feb);
      expect(mar, DateTime(2025, 3, 31));
    });

    test('شهري من 30 نوفمبر: ديسمبر 30 ثم يناير 30', () {
      final r = monthly(start: DateTime(2024, 11, 30));
      expect(r.step(DateTime(2024, 11, 30)), DateTime(2024, 12, 30));
      expect(r.step(DateTime(2024, 12, 30)), DateTime(2025, 1, 30));
    });

    test('كل شهرين (interval=2)', () {
      final r = monthly(start: DateTime(2025, 1, 15), interval: 2);
      expect(r.step(DateTime(2025, 1, 15)), DateTime(2025, 3, 15));
    });

    test('أسبوعي يضيف 7 أيام × الفترة', () {
      final r = monthly(
          start: DateTime(2025, 6, 2), frequency: 'weekly', interval: 2);
      expect(r.step(DateTime(2025, 6, 2)), DateTime(2025, 6, 16));
    });

    test('سنوي يضيف 12 شهراً', () {
      final r = monthly(start: DateTime(2025, 5, 10), frequency: 'yearly');
      expect(r.step(DateTime(2025, 5, 10)), DateTime(2026, 5, 10));
    });
  });

  group('Recurring.nextAfter — أول موعد بعد لحظة معينة', () {
    test('يومي: بعد 10 أيام = موعد اليوم التالي', () {
      final start = DateTime(2025, 1, 1, 9);
      final r = Recurring(
        id: 1,
        type: 'expense',
        amountCents: 100,
        categoryId: 1,
        accountId: 1,
        frequency: 'daily',
        intervalN: 1,
        startDate: start,
        endDate: null,
        nextDate: start,
        autoRecord: false,
        isActive: true,
        note: null,
        createdAt: start,
      );
      final from = DateTime(2025, 1, 10, 15);
      final next = r.nextAfter(from);
      expect(next, DateTime(2025, 1, 11, 9));
    });

    test('يعيد تاريخ البدء نفسه إن كان في المستقبل', () {
      final start = DateTime(2030, 1, 1);
      final r = Recurring(
        id: 1,
        type: 'expense',
        amountCents: 100,
        categoryId: 1,
        accountId: 1,
        frequency: 'monthly',
        intervalN: 1,
        startDate: start,
        endDate: null,
        nextDate: start,
        autoRecord: false,
        isActive: true,
        note: null,
        createdAt: start,
      );
      expect(r.nextAfter(DateTime(2025, 1, 1)), start);
    });
  });

  group('خريطة Recurring ذهاباً وإياباً', () {
    test('toMap/fromMap يحفظ كل الحقول', () {
      final start = DateTime(2025, 3, 1, 10, 30);
      final r = Recurring(
        id: 7,
        type: 'income',
        amountCents: 500000,
        categoryId: 12,
        accountId: 2,
        frequency: 'monthly',
        intervalN: 1,
        startDate: start,
        endDate: DateTime(2026, 3, 1),
        nextDate: DateTime(2025, 4, 1, 10, 30),
        autoRecord: true,
        isActive: false,
        note: 'راتب',
        createdAt: start,
      );
      final back = Recurring.fromMap(r.toMap());
      expect(back.id, 7);
      expect(back.type, 'income');
      expect(back.amountCents, 500000);
      expect(back.startDate, start);
      expect(back.endDate, DateTime(2026, 3, 1));
      expect(back.nextDate, DateTime(2025, 4, 1, 10, 30));
      expect(back.autoRecord, isTrue);
      expect(back.isActive, isFalse);
      expect(back.note, 'راتب');
    });
  });
}
