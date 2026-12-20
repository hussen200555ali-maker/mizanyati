import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import 'package:mizanyati/models/goal.dart';
import 'package:mizanyati/models/income_source.dart';
import 'package:mizanyati/models/recurring.dart';
import 'package:mizanyati/models/transaction.dart';
import 'package:mizanyati/providers/app_data.dart';

/// اختبار تكامل لرحلة مستخدم كاملة على قاعدة بيانات حقيقية (FFI).
///
/// الخطوات متسلسلة عمداً (كل اختبار يبني على سابقه) — رحلة واحدة
/// متصلة تحاكي الاستخدام الفعلي من التهيئة الأولى حتى النسخ الاحتياطي.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  final backupDir = Directory.systemTemp.createTempSync('mizanyati_test');

  setUpAll(() {
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfi;

    // محاكاة path_provider في بيئة الاختبار (يستخدمه النسخ الاحتياطي).
    const channel = MethodChannel('plugins.flutter.io/path_provider');
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(channel, (call) async {
      if (call.method == 'getApplicationDocumentsDirectory') {
        return backupDir.path;
      }
      return null;
    });
  });

  final data = AppData();
  final now = DateTime.now();
  int cashId = 0;
  int foodCatId = 0;
  int salaryCatId = 0;

  group('رحلة المستخدم', () {
    test('1. التهيئة الأولى: حساب نقدي + 16 فئة افتراضية', () async {
      cashId = await data.seedInitialData();
      expect(cashId, greaterThan(0));
      expect(data.accounts.length, 1);
      expect(data.accounts.first.name, 'النقدي');
      expect(data.categories.length, 16);
      expect(data.categories.where((c) => c.type == 'expense').length, 11);
      expect(data.categories.where((c) => c.type == 'income').length, 5);
      foodCatId = data.categories.firstWhere((c) => c.nameKey == 'cat_food').id;
      salaryCatId =
          data.categories.firstWhere((c) => c.nameKey == 'cat_salary').id;
    });

    test('2. إضافة عمليات: دخل + مصروف ضروري + مصروف غير ضروري', () async {
      Future<void> add(String type, int cents, int catId, bool essential,
              String note) =>
          data.addTransaction(AppTransaction(
            id: 0,
            type: type,
            amountCents: cents,
            categoryId: catId,
            accountId: cashId,
            toAccountId: null,
            date: now,
            note: note,
            isEssential: essential,
            recurringId: null,
            createdAt: now,
          ));

      await add('income', 300000, salaryCatId, true, 'راتب الشهر'); // 3000.00
      await add('expense', 50000, foodCatId, true, 'بقالة'); // 500.00
      await add(
          'expense', 25000, foodCatId, false, 'قهوة'); // 250.00 غير ضروري

      final s = data.statsFor(now.year, now.month);
      expect(s.incomeCents, 300000);
      expect(s.expenseCents, 75000);
      expect(s.remainingCents, 225000); // 3000 − 750
      expect(s.nonEssentialCents, 25000);
      expect(s.isCurrentMonth, isTrue);
      expect(s.expenseByCategory[foodCatId], 75000);
      expect(s.dailyExpense[now.day - 1], 75000);
    });

    test('3. العمليات المؤرخة مستقبلاً لا تُحسب في المتبقي الحالي', () async {
      final futureDate = DateTime(now.year, now.month, now.day + 3, 12);
      await data.addTransaction(AppTransaction(
        id: 0,
        type: 'expense',
        amountCents: 10000,
        categoryId: foodCatId,
        accountId: cashId,
        toAccountId: null,
        date: futureDate,
        note: 'مستقبلي',
        isEssential: true,
        recurringId: null,
        createdAt: now,
      ));

      // في إحصاءات الشهر الحالي: مستثناة حتى حلول تاريخها.
      final s = data.statsFor(now.year, now.month);
      expect(s.expenseCents, 75000);

      // عند عرض شهر العملية المستقبلية:
      // - إن كانت في الشهر الحالي: تبقى مستثناة (قاطع الحساب = الآن).
      // - إن كانت في الشهر القادم: تظهر ضمن خطة ذلك الشهر.
      final inCurrentMonth =
          futureDate.month == now.month && futureDate.year == now.year;
      final sFuture = data.statsFor(futureDate.year, futureDate.month);
      expect(sFuture.expenseCents, inCurrentMonth ? 75000 : 85000);
    });

    test('4. التحويلات: ليست دخلاً ولا مصروفاً، وتنقل بين الأرصدة فقط',
        () async {
      // رصيد النقدي قبل التحويل: 300000 دخل − 85000 مصروف (شامل المستقبلي)
      final cashBefore = data.balanceOf(cashId);
      expect(cashBefore, 300000 - 85000);

      await data.addAccount(
          data.accounts.first.copyWith(id: 0, name: 'المصرف'));
      final bankId = data.accounts.firstWhere((a) => a.name == 'المصرف').id;
      final totalBefore = data.totalBalanceCents;

      final before = data.statsFor(now.year, now.month);
      await data.addTransaction(AppTransaction(
        id: 0,
        type: 'transfer',
        amountCents: 50000,
        categoryId: null,
        accountId: cashId,
        toAccountId: bankId,
        date: now,
        note: 'تحويل للمصرف',
        isEssential: true,
        recurringId: null,
        createdAt: now,
      ));

      final after = data.statsFor(now.year, now.month);
      expect(after.incomeCents, before.incomeCents);
      expect(after.expenseCents, before.expenseCents);

      expect(data.balanceOf(cashId), cashBefore - 50000);
      expect(data.balanceOf(bankId), 50000);
      expect(data.totalBalanceCents, totalBefore); // التحويل لا يغير الإجمالي
    });

    test('5. الميزانية: سقف إجمالي + سقف فئة + حذف + نسخ الشهر السابق',
        () async {
      await data.setBudget(0, now.year, now.month, 200000);
      expect(data.statsFor(now.year, now.month).budgetTotalCents, 200000);

      await data.setBudget(foodCatId, now.year, now.month, 30000);
      expect(data.budgetFor(foodCatId, now.year, now.month)?.limitCents,
          30000);

      // سقف بقيمة 0 = حذف السقف
      await data.setBudget(foodCatId, now.year, now.month, 0);
      expect(data.budgetFor(foodCatId, now.year, now.month), isNull);

      // نسخ ميزانية الشهر الحالي إلى الشهر القادم
      await data.setBudget(foodCatId, now.year, now.month, 30000);
      final next = DateTime(now.year, now.month + 1);
      await data.copyBudgetsFromLastMonth(next.year, next.month);
      expect(data.budgetFor(0, next.year, next.month)?.limitCents, 200000);
      expect(
          data.budgetFor(foodCatId, next.year, next.month)?.limitCents, 30000);
    });

    test('6. الأهداف: مساهمات، نسبة الإنجاز، والاكتمال', () async {
      await data.addGoal(Goal(
        id: 0,
        name: 'لابتوب',
        targetCents: 100000, // 1000.00
        targetDate: DateTime(now.year + 1, now.month, now.day),
        icon: 'diamond',
        colorValue: 0xFF5B8BD9,
        note: null,
        isCompleted: false,
        createdAt: now,
      ));
      final goalId = data.goals.first.id;

      // المطلوب شهرياً قبل أي توفير: ~1000 على ~12 شهراً
      final req = data.monthlyRequiredFor(data.goals.first);
      expect(req, isNotNull);
      expect(req!, greaterThan(0));

      final done1 = await data.addContribution(data.goals.first, 40000, null);
      expect(done1, isFalse);
      expect(data.savedCentsFor(goalId), 40000);
      expect(data.goalProgress(data.goals.first), closeTo(0.4, 0.0001));

      final done2 =
          await data.addContribution(data.goals.first, 60000, 'أخيراً');
      expect(done2, isTrue); // اكتمل الهدف بهذه المساهمة
      expect(data.goals.first.isCompleted, isTrue);
      expect(data.savedCentsFor(goalId), 100000);
      expect(data.goalProgress(data.goals.first), 1.0);
    });

    test('7. المتكررات: التسجيل التلقائي يعوّض المواعيد الفائتة', () async {
      final anchor = DateTime(now.year, now.month, now.day - 40, 9);
      await data.addRecurring(Recurring(
        id: 0,
        type: 'expense',
        amountCents: 15000,
        categoryId: foodCatId,
        accountId: cashId,
        frequency: 'monthly',
        intervalN: 1,
        startDate: anchor,
        endDate: null,
        nextDate: anchor,
        autoRecord: true,
        isActive: true,
        note: 'إنترنت',
        createdAt: anchor,
      ));

      // load() يشغّل المحرك: موعدان فاتا (قبل ~40 يوماً و~10 أيام) يُسجّلان.
      await data.load();
      final auto =
          data.transactions.where((t) => t.recurringId != null).toList();
      expect(auto.length, 2);
      expect(auto.every((t) => t.amountCents == 15000), isTrue);

      // الموعد القادم: بعد ~20 يوماً (anchor + شهرين − الآن)
      final r = data.recurrings.firstWhere((x) => x.autoRecord);
      expect(r.nextDate.isAfter(now), isTrue);
      final daysAhead = r.nextDate.difference(now).inDays;
      expect(daysAhead, inInclusiveRange(15, 25));
    });

    test('8. المتكررات: التذكير يظهر مستحقاً ويسجّل يدوياً', () async {
      final past = DateTime(now.year, now.month, now.day - 2, 10);
      await data.addRecurring(Recurring(
        id: 0,
        type: 'income',
        amountCents: 50000,
        categoryId: salaryCatId,
        accountId: cashId,
        frequency: 'monthly',
        intervalN: 1,
        startDate: past,
        endDate: null,
        nextDate: past,
        autoRecord: false,
        isActive: true,
        note: 'بدل نقل',
        createdAt: past,
      ));

      final before = data.transactions.length;
      expect(data.dueReminders.length, 1);

      await data.recordRecurringNow(data.dueReminders.first.id);
      expect(data.transactions.length, before + 1);
      expect(data.dueReminders, isEmpty); // لم يعد مستحقاً
    });

    test('9. مصادر الدخل المتوقعة: توحيد الدوريات إلى شهري', () async {
      Future<void> src(String name, int cents, String freq) =>
          data.addSource(IncomeSource(
            id: 0,
            name: name,
            amountCents: cents,
            frequency: freq,
            accountId: null,
            note: null,
            isActive: true,
            createdAt: now,
          ));

      await src('راتب', 100000, 'monthly');
      await src('دوام جزئي', 25000, 'weekly');
      await src('مكافأة سنوية', 120000, 'yearly');
      await src('هدية', 50000, 'once'); // مرة واحدة: خارج المتوقع الشهري

      final expected = 100000 +
          (25000 * 52 / 12).round() +
          (120000 / 12).round();
      expect(data.expectedMonthlyIncomeCents, expected);

      // تعطيل مصدر يخرجه من الحساب
      await data.toggleSource(data.incomeSources.first);
      expect(data.expectedMonthlyIncomeCents, expected - 100000);
    });

    test('10. حذف الحسابات المستخدمة ممنوع، والتراجع عن حذف عملية يعمل',
        () async {
      // الحساب النقدي مستخدم في عمليات → الحذف يُرفض
      expect(await data.deleteAccount(cashId), isFalse);

      // حذف عملية ثم استرجاعها بنفس المعرف (Undo)
      final tx = data.transactions.first;
      await data.deleteTransaction(tx.id);
      expect(data.transactions.any((t) => t.id == tx.id), isFalse);
      await data.restoreTransaction(tx);
      expect(data.transactions.any((t) => t.id == tx.id), isTrue);
    });

    test('11. النسخ الاحتياطي: تصدير ← مسح ← استيراد كامل', () async {
      final accountsBefore = data.accounts.length;
      final txBefore = data.transactions.length;
      final goalsBefore = data.goals.length;
      final sourcesBefore = data.incomeSources.length;
      final recurringBefore = data.recurrings.length;
      final contributionsBefore = data.contributions.length;
      final budgetsBefore = data.budgets.length;
      expect(txBefore, greaterThan(0));

      final path = await data.exportBackup();
      expect(path, isNotEmpty);

      await data.wipeAll();
      expect(data.accounts, isEmpty);
      expect(data.transactions, isEmpty);
      expect(data.goals, isEmpty);

      final ok = await data.importBackup(path);
      expect(ok, isTrue);
      expect(data.accounts.length, accountsBefore);
      expect(data.transactions.length, txBefore);
      expect(data.goals.length, goalsBefore);
      expect(data.contributions.length, contributionsBefore);
      expect(data.incomeSources.length, sourcesBefore);
      expect(data.recurrings.length, recurringBefore);
      expect(data.budgets.length, budgetsBefore);
    });
  });
}
