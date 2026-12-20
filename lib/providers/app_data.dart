import 'package:flutter/foundation.dart';

import '../core/category_presets.dart';
import '../data/account_repo.dart';
import '../data/backup_service.dart';
import '../data/plan_repo.dart';
import '../data/transaction_repo.dart';
import '../models/account.dart';
import '../models/budget.dart';
import '../models/category.dart';
import '../models/goal.dart';
import '../models/income_source.dart';
import '../models/recurring.dart';
import '../models/transaction.dart';

/// إحصاءات شهر كامل — كل ما تحتاجه الشاشات من أرقام مشتقة.
class MonthStats {
  final int incomeCents;
  final int expenseCents;
  final int remainingCents;
  final int nonEssentialCents;
  final Map<int, int> expenseByCategory;
  final List<int> dailyExpense;
  final int? budgetTotalCents;
  final bool isCurrentMonth;

  const MonthStats({
    required this.incomeCents,
    required this.expenseCents,
    required this.remainingCents,
    required this.nonEssentialCents,
    required this.expenseByCategory,
    required this.dailyExpense,
    required this.budgetTotalCents,
    required this.isCurrentMonth,
  });

  double get savingsRatio =>
      incomeCents <= 0 ? 0 : (incomeCents - expenseCents) / incomeCents;

  double get nonEssentialRatio =>
      expenseCents <= 0 ? 0 : nonEssentialCents / expenseCents;
}

/// المزوّد المركزي: يحمل كل البيانات في الذاكرة (حجم بيانات شخصي صغير)
/// ويحسب كل المشتقات عند الطلب — مصدر حقيقة واحد للواجهات.
class AppData extends ChangeNotifier {
  bool loading = true;

  List<Account> accounts = [];
  List<AppCategory> categories = [];
  List<AppTransaction> transactions = [];
  List<IncomeSource> incomeSources = [];
  List<Goal> goals = [];
  List<GoalContribution> contributions = [];
  List<Recurring> recurrings = [];
  List<Budget> budgets = [];

  /// متكررات «تذكير فقط» حلّ موعدها وتنتظر قرار المستخدم.
  List<Recurring> dueReminders = [];

  Future<void> load() async {
    loading = true;
    notifyListeners();
    await _processAutoRecords();
    await _reloadAll();
    loading = false;
    notifyListeners();
  }

  Future<void> _reloadAll() async {
    final futures = await Future.wait<dynamic>([
      AccountRepo.all(),
      CategoryRepo.all(),
      TransactionRepo.all(),
      IncomeSourceRepo.all(),
      GoalRepo.all(),
      GoalRepo.contributions(),
      RecurringRepo.all(),
      BudgetRepo.all(),
    ]);
    accounts = futures[0] as List<Account>;
    categories = futures[1] as List<AppCategory>;
    transactions = futures[2] as List<AppTransaction>;
    incomeSources = futures[3] as List<IncomeSource>;
    goals = futures[4] as List<Goal>;
    contributions = futures[5] as List<GoalContribution>;
    recurrings = futures[6] as List<Recurring>;
    budgets = futures[7] as List<Budget>;
    dueReminders = recurrings
        .where((r) => r.isActive && !r.autoRecord && !r.nextDate.isAfter(DateTime.now()))
        .toList();
  }

  // ─────────────────────── التهيئة الأولى ───────────────────────

  /// ينشئ الحساب النقدي الافتراضي + الفئات الافتراضية. يعيد معرف الحساب.
  Future<int> seedInitialData() async {
    final now = DateTime.now();
    final accountId = await AccountRepo.insert(Account(
      id: 0,
      name: 'النقدي',
      type: 'cash',
      initialBalanceCents: 0,
      colorValue: 0xFF0E8074,
      icon: 'wallet',
      isArchived: false,
      createdAt: now,
    ));
    var order = 0;
    for (final p in CategoryPresets.all) {
      await CategoryRepo.insert(AppCategory(
        id: 0,
        name: p.nameAr,
        nameKey: p.nameKey,
        icon: p.icon,
        colorValue: p.color,
        type: p.type,
        isCustom: false,
        isArchived: false,
        sortOrder: order++,
        createdAt: now,
      ));
    }
    await load();
    return accountId;
  }

  // ─────────────────────── محرك المتكررات ───────────────────────

  Future<void> _processAutoRecords() async {
    final now = DateTime.now();
    final active = await RecurringRepo.all();
    for (final r in active) {
      if (!r.isActive || !r.autoRecord) continue;
      if (r.nextDate.isAfter(now)) continue;
      var occ = r.nextDate;
      var guard = 0;
      var recorded = false;
      while (!occ.isAfter(now) && guard < 240) {
        if (r.endDate == null || !occ.isAfter(r.endDate!)) {
          await TransactionRepo.insert(AppTransaction(
            id: 0,
            type: r.type,
            amountCents: r.amountCents,
            categoryId: r.categoryId,
            accountId: r.accountId,
            toAccountId: null,
            date: occ,
            note: r.note,
            isEssential: true,
            recurringId: r.id,
            createdAt: occ,
          ));
          recorded = true;
        }
        occ = r.step(occ);
        guard++;
      }
      if (recorded) {
        await RecurringRepo.updateNextDate(r.id, occ);
      }
    }
  }

  /// تسجيل موعد مستحق الآن يدوياً (من قائمة المتكررات أو لافتة «مستحق»).
  Future<void> recordRecurringNow(int id) async {
    Recurring? r;
    for (final x in recurrings) {
      if (x.id == id) {
        r = x;
        break;
      }
    }
    if (r == null) return;
    await TransactionRepo.insert(AppTransaction(
      id: 0,
      type: r.type,
      amountCents: r.amountCents,
      categoryId: r.categoryId,
      accountId: r.accountId,
      toAccountId: null,
      date: DateTime.now(),
      note: r.note,
      isEssential: true,
      recurringId: r.id,
      createdAt: DateTime.now(),
    ));
    await RecurringRepo.updateNextDate(r.id, r.nextAfter(DateTime.now()));
    await load();
  }

  // ─────────────────────── العمليات ───────────────────────

  Future<void> addTransaction(AppTransaction t) async {
    await TransactionRepo.insert(t);
    await _reloadAll();
    notifyListeners();
  }

  Future<void> updateTransaction(AppTransaction t) async {
    await TransactionRepo.update(t);
    await _reloadAll();
    notifyListeners();
  }

  Future<void> deleteTransaction(int id) async {
    await TransactionRepo.delete(id);
    await _reloadAll();
    notifyListeners();
  }

  /// تراجع عن حذف: يعيد العملية كما كانت (Undo).
  Future<void> restoreTransaction(AppTransaction t) async {
    await TransactionRepo.insertWithId(t);
    await _reloadAll();
    notifyListeners();
  }

  // ─────────────────────── الفئات ───────────────────────

  Future<void> addCategory(AppCategory c) async {
    await CategoryRepo.insert(c);
    await _reloadAll();
    notifyListeners();
  }

  Future<void> updateCategory(AppCategory c) async {
    await CategoryRepo.update(c);
    await _reloadAll();
    notifyListeners();
  }

  /// يعيد false إذا كانت الفئة مستخدمة (يُمنع حذفها).
  Future<bool> deleteCategory(int id) async {
    final ok = await CategoryRepo.delete(id);
    if (ok) {
      await _reloadAll();
      notifyListeners();
    }
    return ok;
  }

  // ─────────────────────── الحسابات ───────────────────────

  Future<void> addAccount(Account a) async {
    await AccountRepo.insert(a);
    await _reloadAll();
    notifyListeners();
  }

  Future<void> updateAccount(Account a) async {
    await AccountRepo.update(a);
    await _reloadAll();
    notifyListeners();
  }

  Future<bool> deleteAccount(int id) async {
    final ok = await AccountRepo.delete(id);
    if (ok) {
      await _reloadAll();
      notifyListeners();
    }
    return ok;
  }

  // ─────────────────────── مصادر الدخل ───────────────────────

  Future<void> addSource(IncomeSource s) async {
    await IncomeSourceRepo.insert(s);
    await _reloadAll();
    notifyListeners();
  }

  Future<void> updateSource(IncomeSource s) async {
    await IncomeSourceRepo.update(s);
    await _reloadAll();
    notifyListeners();
  }

  Future<void> toggleSource(IncomeSource s) async {
    await IncomeSourceRepo.update(s.copyWith(isActive: !s.isActive));
    await _reloadAll();
    notifyListeners();
  }

  Future<void> deleteSource(int id) async {
    await IncomeSourceRepo.delete(id);
    await _reloadAll();
    notifyListeners();
  }

  // ─────────────────────── الميزانية ───────────────────────

  Future<void> setBudget(
      int categoryId, int year, int month, int limitCents) async {
    await BudgetRepo.setLimit(categoryId, year, month, limitCents);
    await _reloadAll();
    notifyListeners();
  }

  Future<void> copyBudgetsFromLastMonth(int year, int month) async {
    final prevMonth = month == 1 ? 12 : month - 1;
    final prevYear = month == 1 ? year - 1 : year;
    final source =
        budgets.where((b) => b.year == prevYear && b.month == prevMonth);
    for (final b in source) {
      await BudgetRepo.setLimit(b.categoryId, year, month, b.limitCents);
    }
    await _reloadAll();
    notifyListeners();
  }

  Budget? budgetFor(int categoryId, int year, int month) {
    for (final b in budgets) {
      if (b.categoryId == categoryId && b.year == year && b.month == month) {
        return b;
      }
    }
    return null;
  }

  // ─────────────────────── الأهداف ───────────────────────

  Future<void> addGoal(Goal g) async {
    await GoalRepo.insert(g);
    await _reloadAll();
    notifyListeners();
  }

  Future<void> updateGoal(Goal g) async {
    await GoalRepo.update(g);
    await _reloadAll();
    notifyListeners();
  }

  Future<void> deleteGoal(int id) async {
    await GoalRepo.delete(id);
    await _reloadAll();
    notifyListeners();
  }

  int savedCentsFor(int goalId) {
    var sum = 0;
    for (final c in contributions) {
      if (c.goalId == goalId) sum += c.amountCents;
    }
    return sum;
  }

  double goalProgress(Goal g) =>
      g.targetCents <= 0 ? 0 : (savedCentsFor(g.id) / g.targetCents).clamp(0.0, 1.0);

  /// كم يلزم ادخاره شهرياً للوصول في الموعد؟ null إن لم يحدد موعداً.
  int? monthlyRequiredFor(Goal g) {
    final now = DateTime.now();
    if (g.targetDate == null || g.targetDate!.isBefore(now)) return null;
    var months = (g.targetDate!.year - now.year) * 12 +
        (g.targetDate!.month - now.month);
    if (g.targetDate!.day > now.day) months += 1;
    if (months < 1) months = 1;
    final remaining = g.targetCents - savedCentsFor(g.id);
    if (remaining <= 0) return 0;
    return (remaining / months).ceil();
  }

  /// إضافة توفير؛ تعيد true إذا اكتمل الهدف بهذه المساهمة (للاحتفال!).
  Future<bool> addContribution(Goal g, int amountCents, String? note) async {
    await GoalRepo.addContribution(GoalContribution(
      id: 0,
      goalId: g.id,
      amountCents: amountCents,
      date: DateTime.now(),
      note: note,
    ));
    var justCompleted = false;
    if (!g.isCompleted && savedCentsFor(g.id) + amountCents >= g.targetCents) {
      await GoalRepo.update(g.copyWith(isCompleted: true));
      justCompleted = true;
    }
    await _reloadAll();
    notifyListeners();
    return justCompleted;
  }

  // ─────────────────────── المتكررات ───────────────────────

  Future<void> addRecurring(Recurring r) async {
    await RecurringRepo.insert(r);
    await _reloadAll();
    notifyListeners();
  }

  Future<void> updateRecurring(Recurring r) async {
    await RecurringRepo.update(r);
    await load();
  }

  Future<void> toggleRecurring(Recurring r) async {
    await RecurringRepo.update(r.copyWith(isActive: !r.isActive));
    await load();
  }

  Future<void> deleteRecurring(int id) async {
    await RecurringRepo.delete(id);
    await load();
  }

  // ─────────────────────── الحسابات المشتقة ───────────────────────

  /// رصيد حساب = رصيد ابتدائي + دخل − مصروف + تحويلات واردة − صادرة.
  int balanceOf(int accountId) {
    var balance = 0;
    for (final a in accounts) {
      if (a.id == accountId) balance += a.initialBalanceCents;
    }
    for (final t in transactions) {
      if (t.type == 'income' && t.accountId == accountId) {
        balance += t.amountCents;
      } else if (t.type == 'expense' && t.accountId == accountId) {
        balance -= t.amountCents;
      } else if (t.type == 'transfer') {
        if (t.accountId == accountId) balance -= t.amountCents;
        if (t.toAccountId == accountId) balance += t.amountCents;
      }
    }
    return balance;
  }

  int get totalBalanceCents {
    var sum = 0;
    for (final a in accounts) {
      if (!a.isArchived) sum += balanceOf(a.id);
    }
    return sum;
  }

  AppCategory? categoryById(int? id) {
    if (id == null) return null;
    for (final c in categories) {
      if (c.id == id) return c;
    }
    return null;
  }

  Account? accountById(int? id) {
    if (id == null) return null;
    for (final a in accounts) {
      if (a.id == id) return a;
    }
    return null;
  }

  List<AppTransaction> transactionsOfMonth(int year, int month) {
    final start = DateTime(year, month);
    final end = DateTime(year, month + 1);
    return transactions
        .where((t) => !t.date.isBefore(start) && t.date.isBefore(end))
        .toList();
  }

  /// تعريف «المتبقي» (موحّد في كل التطبيق):
  /// مجموع الدخل المستلم − مجموع المصروف، حتى اللحظة الحالية فقط؛
  /// العمليات المؤرخة مستقبلاً لا تُحسب إلا عند حلول تاريخها.
  MonthStats statsFor(int year, int month) {
    final now = DateTime.now();
    final isCurrent = now.year == year && now.month == month;
    final start = DateTime(year, month);
    final end = DateTime(year, month + 1);
    final daysInMonth = DateTime(year, month + 1, 0).day;
    final cutoff = isCurrent ? now : end;

    var income = 0;
    var expense = 0;
    var nonEssential = 0;
    final byCat = <int, int>{};
    final daily = List<int>.filled(daysInMonth, 0);

    for (final t in transactions) {
      // ضمن الشهر، ولم يسبق لحظة الحساب (المستقبلي لا يُحسب).
      if (t.date.isBefore(start) || !t.date.isBefore(cutoff)) continue;
      if (t.type == 'transfer') continue;
      if (t.type == 'income') {
        income += t.amountCents;
      } else {
        expense += t.amountCents;
        if (!t.isEssential) nonEssential += t.amountCents;
        final cat = t.categoryId ?? 0;
        byCat[cat] = (byCat[cat] ?? 0) + t.amountCents;
        final idx = t.date.day - 1;
        if (idx >= 0 && idx < daysInMonth) daily[idx] += t.amountCents;
      }
    }

    int? budgetTotal;
    for (final b in budgets) {
      if (b.categoryId == 0 && b.year == year && b.month == month) {
        budgetTotal = b.limitCents;
        break;
      }
    }

    return MonthStats(
      incomeCents: income,
      expenseCents: expense,
      remainingCents: income - expense,
      nonEssentialCents: nonEssential,
      expenseByCategory: byCat,
      dailyExpense: daily,
      budgetTotalCents: budgetTotal,
      isCurrentMonth: isCurrent,
    );
  }

  /// متوسط الصرف اليومي: على أساس الأيام المنقضية في الشهر الحالي.
  int dailyAverage(int year, int month, MonthStats stats) {
    final now = DateTime.now();
    final days = stats.isCurrentMonth ? now.day : DateTime(year, month + 1, 0).day;
    if (days <= 0) return 0;
    return stats.expenseCents ~/ days;
  }

  /// إجمالي الدخل الشهري «المتوقع» من المصادر النشطة.
  int get expectedMonthlyIncomeCents {
    var sum = 0;
    for (final s in incomeSources) {
      if (!s.isActive) continue;
      switch (s.frequency) {
        case 'monthly':
          sum += s.amountCents;
        case 'weekly':
          sum += (s.amountCents * 52 / 12).round();
        case 'yearly':
          sum += (s.amountCents / 12).round();
        case 'once':
          break;
        default:
          break;
      }
    }
    return sum;
  }

  // ─────────────────────── النسخ الاحتياطي ───────────────────────

  Future<String> exportBackup() => BackupService.exportToFile();

  Future<bool> importBackup(String path) async {
    final ok = await BackupService.importFromFile(path);
    if (ok) await load();
    return ok;
  }

  Future<void> wipeAll() async {
    await BackupService.wipeAll();
    await load();
  }
}
