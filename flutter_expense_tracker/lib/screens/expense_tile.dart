import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:flutter_expense_tracker/model/expense.dart';
import 'package:flutter_expense_tracker/providers.dart';
import 'package:flutter_expense_tracker/screens/edit_expense_dialog.dart';

class ExpenseTile extends ConsumerWidget {
  const ExpenseTile({super.key, required this.expense});
  final Expense expense;

  static const _pad12 = EdgeInsets.all(12);
  static const _titleStyle = TextStyle(fontSize: 20);
  static const _amountStyle = TextStyle(fontWeight: FontWeight.w600);

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return RepaintBoundary(
      child: Dismissible(
        key: ValueKey(expense.id), // stable key
        background: Container(
          color: Colors.red,
          alignment: Alignment.centerLeft,
          padding: const EdgeInsets.only(left: 20),
          child: const Icon(Icons.delete, color: Colors.white),
        ),
        secondaryBackground: Container(
          color: Colors.red,
          alignment: Alignment.centerRight,
          padding: const EdgeInsets.only(right: 20),
          child: const Icon(Icons.delete, color: Colors.white),
        ),
        onDismissed: (_) async {
          final messenger = ScaffoldMessenger.of(context);
          final notifier = ref.read(
            expenseListProvider.notifier,
          ); // 👈 capture before await
          final removed = expense;

          await notifier.remove(expense.id);

          if (!context.mounted) return;

          messenger.showSnackBar(
            SnackBar(
              content: Text('Deleted "${removed.title}"'),
              action: SnackBarAction(
                label: 'UNDO',
                onPressed: () {
                  // use notifier captured earlier, not ref
                  notifier.add(removed);
                },
              ),
            ),
          );
        },

        child: Card(
          margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          child: Padding(
            padding: _pad12,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(child: Text(expense.title, style: _titleStyle)),
                    IconButton(
                      tooltip: 'Edit',
                      icon: const Icon(Icons.edit),
                      onPressed: () async {
                        final updated = await EditExpenseDialog.show(
                          context,
                          expense,
                        );
                        if (updated != null) {
                          await ref
                              .read(expenseListProvider.notifier)
                              .edit(
                                id: updated.id,
                                title: updated.title,
                                amount: updated.amount,
                                date: updated.date,
                                category: updated.category,
                              );
                        }
                      },
                    ),
                  ],
                ),
                const SizedBox(height: 4),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Text(
                      '₹${expense.amount.toStringAsFixed(2)}',
                      style: _amountStyle,
                    ),
                    Row(
                      children: [
                        Text(expense.category.name.toUpperCase()),
                        const SizedBox(width: 7),
                        Icon(categoryIcons[expense.category]),
                      ],
                    ),
                    Text(expense.formattedDate),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
