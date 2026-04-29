import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:sqflite/sqflite.dart';

import 'models/budget.dart';
import 'models/category.dart';
import 'models/expense.dart';

class AppDatabase {
  AppDatabase._();

  static final AppDatabase instance = AppDatabase._();

  Database? _db;

  Future<Database> get _database async {
    if (_db != null) return _db!;
    final dir = await getApplicationDocumentsDirectory();
    final path = p.join(dir.path, 'expenses.db');
    _db = await openDatabase(
      path,
      version: 1,
      onCreate: _onCreate,
      onConfigure: (db) async => db.execute('PRAGMA foreign_keys = ON'),
    );
    return _db!;
  }

  Future<void> _onCreate(Database db, int version) async {
    await db.execute('''
      CREATE TABLE categories (
        id TEXT PRIMARY KEY,
        name TEXT NOT NULL,
        icon INTEGER NOT NULL,
        color INTEGER NOT NULL
      )
    ''');
    await db.execute('''
      CREATE TABLE expenses (
        id TEXT PRIMARY KEY,
        amount_cents INTEGER NOT NULL,
        category_id TEXT NOT NULL,
        date INTEGER NOT NULL,
        note TEXT,
        FOREIGN KEY (category_id) REFERENCES categories(id)
      )
    ''');
    await db.execute('CREATE INDEX idx_expenses_date ON expenses(date)');
    await db.execute(
        'CREATE INDEX idx_expenses_category ON expenses(category_id)');
    await db.execute('''
      CREATE TABLE budgets (
        id TEXT PRIMARY KEY,
        amount_cents INTEGER NOT NULL,
        category_id TEXT UNIQUE,
        FOREIGN KEY (category_id) REFERENCES categories(id)
      )
    ''');

    final batch = db.batch();
    for (final c in DefaultCategories.all) {
      batch.insert('categories', c.toMap());
    }
    await batch.commit(noResult: true);
  }

  // -------------------- Categories --------------------

  Future<List<ExpenseCategory>> getCategories() async {
    final db = await _database;
    final rows = await db.query('categories', orderBy: 'name');
    return rows.map(ExpenseCategory.fromMap).toList();
  }

  Future<void> upsertCategory(ExpenseCategory category) async {
    final db = await _database;
    await db.insert(
      'categories',
      category.toMap(),
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  // -------------------- Expenses --------------------

  Future<List<Expense>> getExpenses({
    DateTime? from,
    DateTime? to,
    String? categoryId,
    int? limit,
  }) async {
    final db = await _database;
    final where = <String>[];
    final args = <Object?>[];
    if (from != null) {
      where.add('date >= ?');
      args.add(from.millisecondsSinceEpoch);
    }
    if (to != null) {
      where.add('date < ?');
      args.add(to.millisecondsSinceEpoch);
    }
    if (categoryId != null) {
      where.add('category_id = ?');
      args.add(categoryId);
    }
    final rows = await db.query(
      'expenses',
      where: where.isEmpty ? null : where.join(' AND '),
      whereArgs: args.isEmpty ? null : args,
      orderBy: 'date DESC',
      limit: limit,
    );
    return rows.map(Expense.fromMap).toList();
  }

  Future<void> insertExpense(Expense expense) async {
    final db = await _database;
    await db.insert('expenses', expense.toMap());
  }

  Future<void> updateExpense(Expense expense) async {
    final db = await _database;
    await db.update(
      'expenses',
      expense.toMap(),
      where: 'id = ?',
      whereArgs: [expense.id],
    );
  }

  Future<void> deleteExpense(String id) async {
    final db = await _database;
    await db.delete('expenses', where: 'id = ?', whereArgs: [id]);
  }

  /// Sum of `amount_cents` grouped by `category_id` for the given range.
  Future<Map<String, int>> sumByCategory({
    required DateTime from,
    required DateTime to,
  }) async {
    final db = await _database;
    final rows = await db.rawQuery(
      '''
      SELECT category_id, SUM(amount_cents) AS total
      FROM expenses
      WHERE date >= ? AND date < ?
      GROUP BY category_id
      ''',
      [from.millisecondsSinceEpoch, to.millisecondsSinceEpoch],
    );
    return {
      for (final r in rows) r['category_id'] as String: (r['total'] as int?) ?? 0,
    };
  }

  /// Sum of `amount_cents` grouped by calendar month (YYYY-MM) for the year.
  Future<Map<int, int>> sumByMonth(int year) async {
    final from = DateTime(year);
    final to = DateTime(year + 1);
    final db = await _database;
    final rows = await db.rawQuery(
      '''
      SELECT date, amount_cents
      FROM expenses
      WHERE date >= ? AND date < ?
      ''',
      [from.millisecondsSinceEpoch, to.millisecondsSinceEpoch],
    );
    final byMonth = <int, int>{for (var m = 1; m <= 12; m++) m: 0};
    for (final r in rows) {
      final d = DateTime.fromMillisecondsSinceEpoch(r['date'] as int);
      byMonth[d.month] = (byMonth[d.month] ?? 0) + (r['amount_cents'] as int);
    }
    return byMonth;
  }

  Future<int> totalInRange({required DateTime from, required DateTime to}) async {
    final db = await _database;
    final rows = await db.rawQuery(
      'SELECT SUM(amount_cents) AS total FROM expenses WHERE date >= ? AND date < ?',
      [from.millisecondsSinceEpoch, to.millisecondsSinceEpoch],
    );
    return (rows.first['total'] as int?) ?? 0;
  }

  // -------------------- Budgets --------------------

  Future<List<Budget>> getBudgets() async {
    final db = await _database;
    final rows = await db.query('budgets');
    return rows.map(Budget.fromMap).toList();
  }

  Future<void> upsertBudget(Budget budget) async {
    final db = await _database;
    await db.insert(
      'budgets',
      budget.toMap(),
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  Future<void> deleteBudget(String id) async {
    final db = await _database;
    await db.delete('budgets', where: 'id = ?', whereArgs: [id]);
  }
}
