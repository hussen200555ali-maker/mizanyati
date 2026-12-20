import 'package:sqflite/sqflite.dart';

/// قاعدة البيانات المحلية (SQLite) — مخطط إصدار 1.
///
/// قواعد ثابتة:
/// - كل المبالغ INTEGER بالسنت/الفلوس.
/// - كل التواريخ INTEGER (millisecondsSinceEpoch، توقيت محلي).
/// - foreign_keys مفعّلة.
/// - لا أعمدة أرصدة/توفير مخزنة: كلها تُحسب من العمليات والمساهمات.
class AppDb {
  AppDb._();
  static final AppDb instance = AppDb._();
  static Database? _db;

  Future<Database> get database async {
    _db ??= await _open();
    return _db!;
  }

  Future<Database> _open() async {
    final dir = await getDatabasesPath();
    final path = '$dir/mizanyati.db';
    return openDatabase(
      path,
      version: 1,
      onConfigure: (db) async {
        await db.execute('PRAGMA foreign_keys = ON');
      },
      onCreate: (db, v) async {
        final batch = db.batch();
        batch.execute('''
          CREATE TABLE accounts(
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            name TEXT NOT NULL,
            type TEXT NOT NULL DEFAULT 'cash',
            initialBalance INTEGER NOT NULL DEFAULT 0,
            color INTEGER NOT NULL DEFAULT 4280391411,
            icon TEXT NOT NULL DEFAULT 'wallet',
            isArchived INTEGER NOT NULL DEFAULT 0,
            createdAt INTEGER NOT NULL
          )
        ''');
        batch.execute('''
          CREATE TABLE categories(
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            name TEXT NOT NULL,
            nameKey TEXT,
            icon TEXT NOT NULL DEFAULT 'category',
            color INTEGER NOT NULL DEFAULT 4284650803,
            type TEXT NOT NULL DEFAULT 'expense',
            isCustom INTEGER NOT NULL DEFAULT 0,
            isArchived INTEGER NOT NULL DEFAULT 0,
            sortOrder INTEGER NOT NULL DEFAULT 0,
            createdAt INTEGER NOT NULL
          )
        ''');
        batch.execute('''
          CREATE TABLE transactions(
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            type TEXT NOT NULL,
            amount INTEGER NOT NULL,
            categoryId INTEGER REFERENCES categories(id) ON DELETE SET NULL,
            accountId INTEGER REFERENCES accounts(id),
            toAccountId INTEGER REFERENCES accounts(id),
            date INTEGER NOT NULL,
            note TEXT,
            isEssential INTEGER NOT NULL DEFAULT 1,
            recurringId INTEGER,
            createdAt INTEGER NOT NULL
          )
        ''');
        batch.execute(
            'CREATE INDEX idx_tx_date ON transactions(date)');
        batch.execute(
            'CREATE INDEX idx_tx_cat ON transactions(categoryId)');
        batch.execute(
            'CREATE INDEX idx_tx_acc ON transactions(accountId)');
        batch.execute(
            'CREATE INDEX idx_tx_type ON transactions(type)');
        batch.execute('''
          CREATE TABLE budgets(
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            categoryId INTEGER NOT NULL DEFAULT 0,
            month INTEGER NOT NULL,
            year INTEGER NOT NULL,
            limitAmount INTEGER NOT NULL,
            createdAt INTEGER NOT NULL
          )
        ''');
        batch.execute(
            'CREATE UNIQUE INDEX idx_budget_cat ON budgets(categoryId, month, year)');
        batch.execute('''
          CREATE TABLE goals(
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            name TEXT NOT NULL,
            targetAmount INTEGER NOT NULL,
            targetDate INTEGER,
            icon TEXT NOT NULL DEFAULT 'flag',
            color INTEGER NOT NULL DEFAULT 4284650803,
            note TEXT,
            isCompleted INTEGER NOT NULL DEFAULT 0,
            createdAt INTEGER NOT NULL
          )
        ''');
        batch.execute('''
          CREATE TABLE goal_contributions(
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            goalId INTEGER NOT NULL REFERENCES goals(id) ON DELETE CASCADE,
            amount INTEGER NOT NULL,
            date INTEGER NOT NULL,
            note TEXT
          )
        ''');
        batch.execute('''
          CREATE TABLE income_sources(
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            name TEXT NOT NULL,
            amount INTEGER NOT NULL,
            frequency TEXT NOT NULL DEFAULT 'monthly',
            accountId INTEGER REFERENCES accounts(id),
            note TEXT,
            isActive INTEGER NOT NULL DEFAULT 1,
            createdAt INTEGER NOT NULL
          )
        ''');
        batch.execute('''
          CREATE TABLE recurring_transactions(
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            type TEXT NOT NULL,
            amount INTEGER NOT NULL,
            categoryId INTEGER REFERENCES categories(id),
            accountId INTEGER REFERENCES accounts(id),
            frequency TEXT NOT NULL DEFAULT 'monthly',
            intervalN INTEGER NOT NULL DEFAULT 1,
            startDate INTEGER NOT NULL,
            endDate INTEGER,
            nextDate INTEGER NOT NULL,
            autoRecord INTEGER NOT NULL DEFAULT 0,
            isActive INTEGER NOT NULL DEFAULT 1,
            note TEXT,
            createdAt INTEGER NOT NULL
          )
        ''');
        await batch.commit(noResult: true);
      },
    );
  }
}
