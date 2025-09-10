// lib/data/expense_repo.dart
import 'package:flutter/material.dart';
import 'package:uuid/uuid.dart';

import 'package:flutter_expense_tracker/model/expense.dart';
import 'package:flutter_expense_tracker/data_service/local_db.dart';
import 'package:flutter_expense_tracker/data_service/remote_api.dart';

class ExpenseRepo {
  ExpenseRepo({
    required this.local,
    required this.remote,
    required this.enableRemote,
  });

  final LocalDb local;
  final RemoteApi remote;
  final bool enableRemote;

  static const _uuid = Uuid();

  // -------- Read --------

  Future<List<Expense>> getAllLocal() async {
    final list = await local.getExpenses();
    return list;
  }

  Future<List<Expense>> getAllRemote() async {
    final list = await remote.fetchExpenses();
    return list;
  }

  Future<Expense?> getById(String id) => local.getById(id);

  /// ✅ Convenience alias so providers.dart can call `_repo.list()`
  Future<List<Expense>> list() => getAllLocal();

  // -------- Write --------

  /// Create a new expense: write locally first, then fire-and-forget remote.
  Future<Expense> add(Expense e) async {
    final now = DateTime.now().millisecondsSinceEpoch;
    final expense = Expense(
      id: _uuid.v4(),
      amount: e.amount,
      title: e.title.trim(),
      category: e.category,
      date: e.date,
      updatedAt: now,
    );

    await local.upsert(expense); // ✅ persist in DB

    if (enableRemote) {
      // fire-and-forget server update
      // ignore: unawaited_futures
      remote
          .create(expense)
          .then((server) => local.upsert(server))
          .catchError((err) => debugPrint('[Repo] remote.create failed: $err'));
    }

    return expense;
  }

  /// Edit fields; positional order matches controller usage
  Future<Expense> edit(
    String id,
    String title,
    Category category,
    double amount,
    DateTime date,
  ) async {
    final existing = await local.getById(id);
    if (existing == null) {
      throw StateError('Expense $id not found');
    }

    final now = DateTime.now().millisecondsSinceEpoch;
    final updated = existing.copyWith(
      title: title.trim(),
      category: category,
      amount: amount,
      date: date,
      updatedAt: now,
    );

    await local.upsert(updated);

    if (enableRemote) {
      // fire-and-forget server update
      // ignore: unawaited_futures
      remote
          .update(updated)
          .then((server) => local.upsert(server))
          .catchError((err) => debugPrint('[Repo] remote.update failed: $err'));
    }

    return updated;
  }

  Future<void> remove(String id) async {
    await local.deleteById(id);

    if (enableRemote) {
      // fire-and-forget remote delete
      // ignore: unawaited_futures
      remote
          .delete(id)
          .catchError((err) => debugPrint('[Repo] remote.delete failed: $err'));
    }
  }

  // -------- Sync --------

  /// Pull-merge from server into local.
  /// If a local row exists, keep the one with newer `updatedAt`.
  Future<void> syncFromServer() async {
    if (!enableRemote) return;

    final remoteExpenses = await remote.fetchExpenses();
    final localExpenses = await local.getExpenses();
    final localById = {for (final e in localExpenses) e.id: e};

    for (final r in remoteExpenses) {
      final l = localById[r.id];
      if (l == null) {
        await local.upsert(r);
      } else if (r.updatedAt > l.updatedAt) {
        await local.updateExpense(r);
      }
      // else: keep local copy
    }
  }
}
