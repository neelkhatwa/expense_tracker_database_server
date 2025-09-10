// lib/providers.dart
import 'dart:async';

import 'package:flutter_expense_tracker/net/connectivity_providers.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_expense_tracker/model/expense.dart';

import 'package:flutter_expense_tracker/data_service/local_db.dart';
import 'package:flutter_expense_tracker/data_service/remote_api.dart';
import 'package:flutter_expense_tracker/data_service/expense_repository.dart';

/// Data sources
final localDbProvider = Provider<LocalDb>((ref) => LocalDb.instance);
final remoteApiProvider = Provider<RemoteApi>((ref) => RemoteApi());

/// Repository built from concrete instances (not ProviderListenable)
final expenseRepositoryProvider = Provider<ExpenseRepo>((ref) {
  final local = ref.watch(localDbProvider);
  final remote = ref.watch(remoteApiProvider);
  final online = ref.watch(isOnlineProvider);
  return ExpenseRepo(local: local, remote: remote, enableRemote: online);
});

/// Async controller for a list of expenses
class ExpenseListController extends AsyncNotifier<List<Expense>> {
  late final ExpenseRepo _repo;

  @override
  Future<List<Expense>> build() async {
    _repo = ref.read(expenseRepositoryProvider);

    // 👉 LOCAL-ONLY read, must return quickly
    final local = await _repo.getAllLocal();

    // Optional: background sync (doesn't block UI)
    // ignore: unawaited_futures
    _repo.syncFromServer().then((_) => refresh());
    return local;
  }

  Future<List<Expense>> getAllExpenses() async {
    return await _repo.getAllLocal();
  }

  Future<void> refresh() async {
    try {
      final local = await _repo.getAllLocal(); // LOCAL ONLY
      state = AsyncData(local);
    } catch (e, st) {
      state = AsyncError(e, st);
    }
  }

  Future<void> sync() async {
    await _repo.syncFromServer();
    await refresh();
  }

  // ExpenseListController.add

  // providers.dart
  Future<void> add(Expense draft) async {
    try {
      // Save in database
      await _repo.add(draft);

      // Always reload from database so UI matches DB
      final fresh = await _repo.list();
      state = AsyncData(fresh);
    } catch (e, st) {
      state = AsyncError(e, st);
    }
  }

  /// Wrapper using named args; repo expects positional in this order:
  /// (id, title, category, amount, date)
  Future<void> edit({
    required String id,
    required String title,
    required double amount,
    required Category category,
    required DateTime date,
  }) async {
    final updatedExpense = await _repo.edit(id, title, category, amount, date);
    final list = <Expense>[...(state.value ?? const <Expense>[])];
    final idx = list.indexWhere((e) => e.id == id);
    if (idx != -1) list[idx] = updatedExpense;
    list.sort((a, b) => b.updatedAt.compareTo(a.updatedAt));
    state = AsyncData(list);
  }

  Future<void> remove(String id) async {
    await _repo.remove(id);
    final list = <Expense>[...(state.value ?? const <Expense>[])];
    list.removeWhere((e) => e.id == id);
    state = AsyncData(list);
  }

  Future<void> pushLocalToServerOnce() async {
    try {
      final items = await _repo.getAllLocal();
      for (final e in items) {
        try {
          await _repo.remote.create(e); // ok to ignore 409s if server upserts
        } catch (_) {}
      }
    } catch (_) {}
  }
}

/// Provider for the controller
final expenseListProvider =
    AsyncNotifierProvider<ExpenseListController, List<Expense>>(
      ExpenseListController.new,
    );
