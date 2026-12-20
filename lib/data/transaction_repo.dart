import '../models/income_source.dart';
import '../models/recurring.dart';
import '../models/transaction.dart';
import 'app_db.dart';

/// مستودع العمليات المالية.
class TransactionRepo {
  static Future<List<AppTransaction>> all() async {
    final db = await AppDb.instance.database;
    final rows = await db.query('transactions', orderBy: 'date DESC, id DESC');
    return rows.map(AppTransaction.fromMap).toList();
  }

  static Future<int> insert(AppTransaction t) async {
    final db = await AppDb.instance.database;
    return db.insert('transactions', _noId(t.toMap()));
  }

  /// إدراج مع الحفاظ على المعرف (للاستيراد من نسخة احتياطية).
  static Future<void> insertWithId(AppTransaction t) async {
    final db = await AppDb.instance.database;
    await db.insert('transactions', t.toMap(),
        conflictAlgorithm: ConflictAlgorithm.replace);
  }

  static Future<void> update(AppTransaction t) async {
    final db = await AppDb.instance.database;
    await db.update('transactions', t.toMap(),
        where: 'id = ?', whereArgs: [t.id]);
  }

  static Future<void> delete(int id) async {
    final db = await AppDb.instance.database;
    await db.delete('transactions', where: 'id = ?', whereArgs: [id]);
  }

  static Map<String, Object?> _noId(Map<String, Object?> m) {
    final copy = Map<String, Object?>.from(m)..remove('id');
    return copy;
  }
}

/// مستودع مصادر الدخل.
class IncomeSourceRepo {
  static Future<List<IncomeSource>> all() async {
    final db = await AppDb.instance.database;
    final rows =
        await db.query('income_sources', orderBy: 'isActive DESC, id ASC');
    return rows.map(IncomeSource.fromMap).toList();
  }

  static Future<int> insert(IncomeSource s) async {
    final db = await AppDb.instance.database;
    return db.insert('income_sources', _noId(s.toMap()));
  }

  static Future<void> insertWithId(IncomeSource s) async {
    final db = await AppDb.instance.database;
    await db.insert('income_sources', s.toMap(),
        conflictAlgorithm: ConflictAlgorithm.replace);
  }

  static Future<void> update(IncomeSource s) async {
    final db = await AppDb.instance.database;
    await db.update('income_sources', s.toMap(),
        where: 'id = ?', whereArgs: [s.id]);
  }

  static Future<void> delete(int id) async {
    final db = await AppDb.instance.database;
    await db.delete('income_sources', where: 'id = ?', whereArgs: [id]);
  }

  static Map<String, Object?> _noId(Map<String, Object?> m) {
    final copy = Map<String, Object?>.from(m)..remove('id');
    return copy;
  }
}

/// مستودع العمليات المتكررة.
class RecurringRepo {
  static Future<List<Recurring>> all() async {
    final db = await AppDb.instance.database;
    final rows = await db.query('recurring_transactions',
        orderBy: 'isActive DESC, nextDate ASC');
    return rows.map(Recurring.fromMap).toList();
  }

  static Future<int> insert(Recurring r) async {
    final db = await AppDb.instance.database;
    return db
        .insert('recurring_transactions', _noId(r.toMap()));
  }

  static Future<void> insertWithId(Recurring r) async {
    final db = await AppDb.instance.database;
    await db.insert('recurring_transactions', r.toMap(),
        conflictAlgorithm: ConflictAlgorithm.replace);
  }

  static Future<void> update(Recurring r) async {
    final db = await AppDb.instance.database;
    await db.update('recurring_transactions', r.toMap(),
        where: 'id = ?', whereArgs: [r.id]);
  }

  static Future<void> updateNextDate(int id, DateTime next) async {
    final db = await AppDb.instance.database;
    await db.update(
        'recurring_transactions', {'nextDate': next.millisecondsSinceEpoch},
        where: 'id = ?', whereArgs: [id]);
  }

  static Future<void> delete(int id) async {
    final db = await AppDb.instance.database;
    await db.delete('recurring_transactions', where: 'id = ?', whereArgs: [id]);
  }

  static Map<String, Object?> _noId(Map<String, Object?> m) {
    final copy = Map<String, Object?>.from(m)..remove('id');
    return copy;
  }
}
