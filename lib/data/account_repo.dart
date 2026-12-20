import '../models/account.dart';
import '../models/category.dart';
import 'app_db.dart';

/// مستودع الحسابات والفئات.
class AccountRepo {
  static Future<List<Account>> all() async {
    final db = await AppDb.instance.database;
    final rows = await db.query('accounts',
        orderBy: 'isArchived ASC, id ASC');
    return rows.map(Account.fromMap).toList();
  }

  static Future<int> insert(Account a) async {
    final db = await AppDb.instance.database;
    return db.insert('accounts', _noId(a.toMap()));
  }

  static Future<void> update(Account a) async {
    final db = await AppDb.instance.database;
    await db.update('accounts', a.toMap(), where: 'id = ?', whereArgs: [a.id]);
  }

  /// حذف حساب — يُرفض إذا كان مستخدماً في عمليات أو مصادر دخل أو متكررات.
  static Future<bool> delete(int id) async {
    final db = await AppDb.instance.database;
    final tx = Sqflite.firstIntValue(await db.rawQuery(
        'SELECT COUNT(*) FROM transactions WHERE accountId = ? OR toAccountId = ?',
        [id, id]));
    final src = Sqflite.firstIntValue(await db.rawQuery(
        'SELECT COUNT(*) FROM income_sources WHERE accountId = ?', [id]));
    final rec = Sqflite.firstIntValue(await db.rawQuery(
        'SELECT COUNT(*) FROM recurring_transactions WHERE accountId = ?',
        [id]));
    if ((tx ?? 0) + (src ?? 0) + (rec ?? 0) > 0) return false;
    await db.delete('accounts', where: 'id = ?', whereArgs: [id]);
    return true;
  }

  static Map<String, Object?> _noId(Map<String, Object?> m) {
    final copy = Map<String, Object?>.from(m)..remove('id');
    return copy;
  }
}

/// مستودع الفئات.
class CategoryRepo {
  static Future<List<AppCategory>> all() async {
    final db = await AppDb.instance.database;
    final rows = await db.query('categories',
        orderBy: 'isArchived ASC, sortOrder ASC, id ASC');
    return rows.map(AppCategory.fromMap).toList();
  }

  static Future<int> insert(AppCategory c) async {
    final db = await AppDb.instance.database;
    return db.insert('categories', _noId(c.toMap()));
  }

  static Future<void> update(AppCategory c) async {
    final db = await AppDb.instance.database;
    await db.update('categories', c.toMap(),
        where: 'id = ?', whereArgs: [c.id]);
  }

  /// حذف فئة — يُرفض إذا كانت مستخدمة في عمليات أو ميزانية أو متكرر.
  static Future<bool> delete(int id) async {
    final db = await AppDb.instance.database;
    final tx = Sqflite.firstIntValue(await db
        .rawQuery('SELECT COUNT(*) FROM transactions WHERE categoryId = ?', [id]));
    final b = Sqflite.firstIntValue(await db
        .rawQuery('SELECT COUNT(*) FROM budgets WHERE categoryId = ?', [id]));
    final rec = Sqflite.firstIntValue(await db.rawQuery(
        'SELECT COUNT(*) FROM recurring_transactions WHERE categoryId = ?',
        [id]));
    if ((tx ?? 0) + (b ?? 0) + (rec ?? 0) > 0) return false;
    await db.delete('categories', where: 'id = ?', whereArgs: [id]);
    return true;
  }

  static Map<String, Object?> _noId(Map<String, Object?> m) {
    final copy = Map<String, Object?>.from(m)..remove('id');
    return copy;
  }
}
