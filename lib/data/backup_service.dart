import 'dart:convert';
import 'dart:io';

import 'package:path_provider/path_provider.dart';
import 'package:sqflite/sqflite.dart';

import 'app_db.dart';

/// تصدير/استيراد نسخة احتياطية JSON كاملة (استبدال كامل عند الاستيراد).
class BackupService {
  static Future<Map<String, Object?>> _snapshot() async {
    final db = await AppDb.instance.database;
    Future<List<Map<String, Object?>>> table(String name) =>
        db.query(name);
    return {
      'app': 'mizanyati',
      'schemaVersion': 1,
      'exportedAt': DateTime.now().millisecondsSinceEpoch,
      'accounts': await table('accounts'),
      'categories': await table('categories'),
      'transactions': await table('transactions'),
      'income_sources': await table('income_sources'),
      'budgets': await table('budgets'),
      'goals': await table('goals'),
      'goal_contributions': await table('goal_contributions'),
      'recurring_transactions': await table('recurring_transactions'),
    };
  }

  /// يكتب ملف النسخة الاحتياطية ويعيد مساره.
  static Future<String> exportToFile() async {
    final data = await _snapshot();
    final dir = await getApplicationDocumentsDirectory();
    final now = DateTime.now();
    final stamp =
        '${now.year}${_p(now.month)}${_p(now.day)}_${_p(now.hour)}${_p(now.minute)}';
    final file = File('${dir.path}/mizanyati_backup_$stamp.json');
    await file.writeAsString(jsonEncode(data), flush: true);
    return file.path;
  }

  static String _p(int v) => v.toString().padLeft(2, '0');

  /// استيراد نسخة احتياطية (استبدال كامل للبيانات الحالية).
  /// يعيد true عند النجاح.
  static Future<bool> importFromFile(String path) async {
    final file = File(path);
    if (!await file.exists()) return false;
    final Map<String, dynamic> data;
    try {
      data = jsonDecode(await file.readAsString()) as Map<String, dynamic>;
    } catch (_) {
      return false;
    }
    if (data['app'] != 'mizanyati') return false;

    final db = await AppDb.instance.database;
    await db.transaction((txn) async {
      await txn.delete('transactions');
      await txn.delete('recurring_transactions');
      await txn.delete('goal_contributions');
      await txn.delete('goals');
      await txn.delete('budgets');
      await txn.delete('income_sources');
      await txn.delete('categories');
      await txn.delete('accounts');

      Future<void> put(String table, List<dynamic>? rows) async {
        for (final r in (rows ?? const [])) {
          await txn.insert(table, r as Map<String, Object?>,
              conflictAlgorithm: ConflictAlgorithm.replace);
        }
      }

      await put('accounts', data['accounts'] as List<dynamic>?);
      await put('categories', data['categories'] as List<dynamic>?);
      await put('income_sources', data['income_sources'] as List<dynamic>?);
      await put('budgets', data['budgets'] as List<dynamic>?);
      await put('goals', data['goals'] as List<dynamic>?);
      await put('goal_contributions',
          data['goal_contributions'] as List<dynamic>?);
      await put('recurring_transactions',
          data['recurring_transactions'] as List<dynamic>?);
      await put('transactions', data['transactions'] as List<dynamic>?);
    });
    return true;
  }

  /// حذف كل البيانات.
  static Future<void> wipeAll() async {
    final db = await AppDb.instance.database;
    await db.transaction((txn) async {
      await txn.delete('transactions');
      await txn.delete('recurring_transactions');
      await txn.delete('goal_contributions');
      await txn.delete('goals');
      await txn.delete('budgets');
      await txn.delete('income_sources');
      await txn.delete('categories');
      await txn.delete('accounts');
    });
  }

  /// تحقق سريع من قابلية الملف للاستيراد دون تنفيذ.
  static Future<bool> looksValid(String path) async {
    try {
      final file = File(path);
      if (!await file.exists()) return false;
      final data = jsonDecode(await file.readAsString());
      return data is Map && data['app'] == 'mizanyati';
    } catch (_) {
      return false;
    }
  }
}
