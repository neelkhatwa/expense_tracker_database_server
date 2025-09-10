import 'package:flutter/material.dart';
import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';

import 'package:flutter_expense_tracker/model/expense.dart';

const kDbName = 'app.db';
const kTableExpenses = 'expenses';

class LocalDb {
  LocalDb._();
  static final LocalDb instance = LocalDb._();

  Database? _db;
  Database get db {
    final d = _db;
    if (d == null) {
      throw StateError(
        'LocalDb not initialized. Call await LocalDb.instance.init() first.',
      );
    }
    return d;
  }

  Future<void> init() async {
    final path = p.join(await getDatabasesPath(), kDbName);
    _db = await openDatabase(
      path,
      version: 1,
      onCreate: (db, version) async {
        await _createV1(db);
      },
    );
  }

  // ---------- CRUD ----------

  // local_db.dart (example)
  Future<void> upsert(Expense e) async {
    final data = {
      'id': e.id,
      'amount': e.amount,
      'title': e.title,
      'category': e.category.name, // or int, whichever you use
      'date_epoch_ms': e.date.millisecondsSinceEpoch,
      'updated_at': e.updatedAt,
    };

    await db.insert(
      'expenses',
      data,
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  Future<void> updateExpense(Expense e) async {
    await db.update(
      kTableExpenses,
      e.toDbMap(),
      where: 'id = ?',
      whereArgs: [e.id],
    );
  }

  Future<int> deleteById(String id) async {
    return db.delete(kTableExpenses, where: 'id = ?', whereArgs: [id]);
  }

  Future<Expense?> getById(String id) async {
    final rows = await db.query(
      kTableExpenses,
      where: 'id = ?',
      whereArgs: [id],
      limit: 1,
    );
    if (rows.isEmpty) return null;
    return Expense.fromDbMap(rows.first);
  }

  Future<List<Expense>> getExpenses() async {
    // 🔎 add a log to verify this runs
    debugPrint(
      '---------------------------getExpenses function is running----------------------------------',
    );
    debugPrint('[DB] getExpenses()');
    final rows = await _db!.query('expenses', orderBy: 'updated_at DESC');
    return rows.map((m) => Expense.fromDbMap(m)).toList();
  }

  Future<List<Expense>> list({
    String? categoryName, // e.g. Category.food.name
    DateTime? from,
    DateTime? to,
    int? limit,
    int? offset,
    String orderBy = 'date_epoch_ms DESC, updated_at DESC',
  }) async {
    final where = <String>[];
    final args = <Object?>[];

    if (categoryName != null) {
      where.add('category = ?');
      args.add(categoryName);
    }
    if (from != null) {
      where.add('date_epoch_ms >= ?');
      args.add(from.millisecondsSinceEpoch);
    }
    if (to != null) {
      where.add('date_epoch_ms < ?');
      args.add(to.millisecondsSinceEpoch);
    }

    final rows = await db.query(
      kTableExpenses,
      where: where.isEmpty ? null : where.join(' AND '),
      whereArgs: args,
      orderBy: orderBy,
      limit: limit,
      offset: offset,
    );

    return rows.map(Expense.fromDbMap).toList();
  }

  // ---------- Schema helpers ----------

  Future<void> _createV1(Database db) async {
    await db.execute('''CREATE TABLE expenses(
    id TEXT PRIMARY KEY,
    amount REAL NOT NULL,
    title TEXT NOT NULL,
    category TEXT NOT NULL,
    date_epoch_ms INTEGER NOT NULL,
    updated_at INTEGER NOT NULL
  )
''');
    await db.execute(
      'CREATE INDEX idx_expenses_date ON $kTableExpenses(date_epoch_ms);',
    );
    await db.execute(
      'CREATE INDEX idx_expenses_category ON $kTableExpenses(category);',
    );
    await db.execute(
      'CREATE INDEX idx_expenses_updated_at ON $kTableExpenses(updated_at);',
    );
  }
}
