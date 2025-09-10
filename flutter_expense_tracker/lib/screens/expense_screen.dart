// ignore_for_file: file_names
import 'package:flutter/material.dart';
import 'package:flutter_expense_tracker/net/connectivity_banner.dart';
import 'package:flutter_expense_tracker/net/connectivity_providers.dart';
import 'package:flutter_expense_tracker/providers.dart';
import 'package:flutter_expense_tracker/screens/new_expense.dart';
import 'package:flutter_expense_tracker/screens/piechart.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_expense_tracker/screens/expense_tile.dart'; // <-- add this

class ExpenseScreen extends ConsumerStatefulWidget {
  const ExpenseScreen({super.key});

  @override
  ConsumerState<ExpenseScreen> createState() => ExpenseScreenState();
}

class ExpenseScreenState extends ConsumerState<ExpenseScreen> {
  @override
  Widget build(BuildContext context) {
    final expensesAsync = ref.watch(expenseListProvider);
    final online = ref.watch(isOnlineProvider);
    debugPrint('isOnlineProvider = $online');

    void openPieChartOverlay() {
      showModalBottomSheet(
        useSafeArea: true,
        isScrollControlled: true,
        context: context,
        backgroundColor: Colors.white, // optional: override transparent corners
        builder: (ctx) => SizedBox(
          height: MediaQuery.of(ctx).size.height, // full height
          child: ExpensePieChart(
            expenses: ref.watch(expenseListProvider).value ?? [],
          ),
        ),
      );
    }

    void openAddExpenseOverlay() {
      showModalBottomSheet(
        useSafeArea: true,
        isScrollControlled: true,
        context: context,
        backgroundColor: Colors.white, // optional: override transparent corners
        builder: (ctx) => SizedBox(
          height: MediaQuery.of(ctx).size.height, // full height
          child: const NewExpense(),
        ),
      );
    }

    return Scaffold(
      appBar: AppBar(
        title: const Text('Expense Tracker'),
        centerTitle: true,
        leading: IconButton(
          tooltip: 'Pie Chart',
          onPressed: openPieChartOverlay,
          icon: const Icon(Icons.pie_chart),
        ),
        actions: [
          IconButton(
            tooltip: 'Sync from Server',
            onPressed: () {
              ref.read(expenseListProvider.notifier).pushLocalToServerOnce();
              ref.read(expenseListProvider.notifier).sync();
            },
            icon: const Icon(Icons.sync),
          ),
          IconButton(
            tooltip: 'Refresh Local',
            onPressed: () {
              ref.read(expenseListProvider.notifier).refresh();
            },
            icon: const Icon(Icons.refresh),
          ),
        ],
      ),
      body: expensesAsync.when(
        loading: () => const _Centered(child: CircularProgressIndicator()),
        error: (e, st) => _Centered(child: Text('Error: $e')),
        data: (expenses) {
          if (expenses.isEmpty) {
            return const _Centered(child: Text('No expenses yet.'));
          }
          return ListView.separated(
            physics: const BouncingScrollPhysics(),
            cacheExtent: 800,
            itemCount: expenses.length,
            separatorBuilder: (_, __) => const Divider(height: 0),
            itemBuilder: (_, i) => ExpenseTile(expense: expenses[i]),
          );
        },
      ),

      floatingActionButton: FloatingActionButton(
        onPressed: openAddExpenseOverlay,
        child: Icon(Icons.add),
      ),
      floatingActionButtonLocation: FloatingActionButtonLocation.endDocked,
      bottomNavigationBar: const ConnectivityBanner(),
    );
  }
}

class _Centered extends StatelessWidget {
  const _Centered({required this.child});
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 24),
        child: child,
      ),
    );
  }
}
