import '../models/budget.dart';
import '../models/goal.dart';
import 'app_db.dart';

/// مستودع الميزانيات الشهرية.
class BudgetRepo {
  static Future<List<Budget>> all() async {
    final db = await AppDb.instance.database;
    final rows = await db.query('budgets', orderBy: 'categoryId ASC');
    return rows.map(Budget.fromMap).toList();
  }

  /// تعيين سقف (upsert)؛ حذف السقف عند 0.
  static Future<void> setLimit(
      int categoryId, int year, int month, int limitCents) async {
    final db = await AppDb.instance.database;
    if (limitCents <= 0) {
      await db.delete('budgets',
          where: 'categoryId = ? AND year = ? AND month = ?',
          whereArgs: [categoryId, year, month]);
      return;
    }
    await db.insert(
      'budgets',
      {
        'categoryId': categoryId,
        'year': year,
        'month': month,
        'limitAmount': limitCents,
        'createdAt': DateTime.now().millisecondsSinceEpoch,
      },
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  static Future<void> insertWithId(Budget b) async {
    final db = await AppDb.instance.database;
    await db.insert('budgets', b.toMap(),
        conflictAlgorithm: ConflictAlgorithm.replace);
  }
}

/// مستودع الأهداف ومساهمات التوفير.
class GoalRepo {
  static Future<List<Goal>> all() async {
    final db = await AppDb.instance.database;
    final rows = await db.query('goals',
        orderBy: 'isCompleted ASC, targetDate IS NULL, targetDate ASC, id ASC');
    return rows.map(Goal.fromMap).toList();
  }

  static Future<int> insert(Goal g) async {
    final db = await AppDb.instance.database;
    return db.insert('goals', _noId(g.toMap()));
  }

  static Future<void> insertWithId(Goal g) async {
    final db = await AppDb.instance.database;
    await db.insert('goals', g.toMap(),
        conflictAlgorithm: ConflictAlgorithm.replace);
  }

  static Future<void> update(Goal g) async {
    final db = await AppDb.instance.database;
    await db.update('goals', g.toMap(), where: 'id = ?', whereArgs: [g.id]);
  }

  static Future<void> delete(int id) async {
    final db = await AppDb.instance.database;
    await db.delete('goals', where: 'id = ?', whereArgs: [id]);
  }

  static Future<List<GoalContribution>> contributions() async {
    final db = await AppDb.instance.database;
    final rows =
        await db.query('goal_contributions', orderBy: 'date DESC, id DESC');
    return rows.map(GoalContribution.fromMap).toList();
  }

  static Future<int> addContribution(GoalContribution c) async {
    final db = await AppDb.instance.database;
    return db.insert('goal_contributions', _noId(c.toMap()));
  }

  static Future<void> insertContributionWithId(GoalContribution c) async {
    final db = await AppDb.instance.database;
    await db.insert('goal_contributions', c.toMap(),
        conflictAlgorithm: ConflictAlgorithm.replace);
  }

  static Map<String, Object?> _noId(Map<String, Object?> m) {
    final copy = Map<String, Object?>.from(m)..remove('id');
    return copy;
  }
}
