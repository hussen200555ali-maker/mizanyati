import 'package:flutter_test/flutter_test.dart';
import 'package:mizanyati/models/transaction.dart';
import 'package:mizanyati/models/account.dart';
import 'package:mizanyati/models/goal.dart';

void main() {
  group('AppTransaction — خريطة ذهاباً وإياباً', () {
    test('كل الحقول تُستعاد كما كانت', () {
      final t = AppTransaction(
        id: 3,
        type: 'transfer',
        amountCents: 7500,
        categoryId: null,
        accountId: 1,
        toAccountId: 2,
        date: DateTime(2025, 6, 15, 14, 30),
        note: 'تحويل',
        isEssential: false,
        recurringId: 9,
        createdAt: DateTime(2025, 6, 15),
      );
      final back = AppTransaction.fromMap(t.toMap());
      expect(back.id, 3);
      expect(back.type, 'transfer');
      expect(back.amountCents, 7500);
      expect(back.categoryId, isNull);
      expect(back.accountId, 1);
      expect(back.toAccountId, 2);
      expect(back.date, DateTime(2025, 6, 15, 14, 30));
      expect(back.note, 'تحويل');
      expect(back.isEssential, isFalse);
      expect(back.recurringId, 9);
    });

    test('copyWith يغير الحقل المطلوب فقط', () {
      final t = AppTransaction(
        id: 1,
        type: 'expense',
        amountCents: 100,
        categoryId: 2,
        accountId: 1,
        toAccountId: null,
        date: DateTime(2025, 1, 1),
        note: null,
        isEssential: true,
        recurringId: null,
        createdAt: DateTime(2025, 1, 1),
      );
      final t2 = t.copyWith(amountCents: 200, note: 'جديد');
      expect(t2.amountCents, 200);
      expect(t2.note, 'جديد');
      expect(t2.type, 'expense');
      expect(t2.date, t.date);
    });
  });

  group('Account — خريطة ذهاباً وإياباً', () {
    test('الحفظ والاستعادة', () {
      final a = Account(
        id: 1,
        name: 'الرئيسي',
        type: 'bank',
        initialBalanceCents: 100000,
        colorValue: 0xFF0E8074,
        icon: 'wallet',
        isArchived: false,
        createdAt: DateTime(2025, 1, 1),
      );
      final back = Account.fromMap(a.toMap());
      expect(back.name, 'الرئيسي');
      expect(back.type, 'bank');
      expect(back.initialBalanceCents, 100000);
      expect(back.colorValue, 0xFF0E8074);
      expect(back.isArchived, isFalse);
    });
  });

  group('Goal — خريطة ذهاباً وإياباً', () {
    test('الحفظ والاستعادة', () {
      final g = Goal(
        id: 1,
        name: 'سيارة',
        targetCents: 50000000,
        targetDate: DateTime(2027, 12, 31),
        icon: 'car_repair',
        colorValue: 0xFF5B8BD9,
        note: 'هدف طويل المدى',
        isCompleted: false,
        createdAt: DateTime(2025, 1, 1),
      );
      final back = Goal.fromMap(g.toMap());
      expect(back.name, 'سيارة');
      expect(back.targetCents, 50000000);
      expect(back.targetDate, DateTime(2027, 12, 31));
      expect(back.isCompleted, isFalse);
    });
  });
}
