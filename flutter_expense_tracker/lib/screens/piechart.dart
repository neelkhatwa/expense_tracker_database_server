import 'package:flutter_expense_tracker/model/expense.dart';
import 'package:syncfusion_flutter_charts/charts.dart';
import 'package:flutter/material.dart';

class ExpensePieChart extends StatelessWidget {
  const ExpensePieChart({super.key, required this.expenses});
  final List<Expense> expenses;

  @override
  Widget build(BuildContext context) {
    if (expenses.isEmpty) {
      return const Center(child: Text('No data'));
    }

    final total = expenses.fold<double>(0, (s, e) => s + e.amount);
    final byCategory = <String, double>{};
    for (final e in expenses) {
      byCategory.update(
        e.category.name,
        (v) => v + e.amount,
        ifAbsent: () => e.amount,
      );
    }
    final data = byCategory.entries
        .map((e) => _Slice(e.key, e.value, e.value / total))
        .toList();

    return Scaffold(
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: SfCircularChart(
          series: <PieSeries<_Slice, String>>[
            PieSeries<_Slice, String>(
              dataSource: data,
              xValueMapper: (s, _) => s.category,
              yValueMapper: (s, _) => s.amount,
              dataLabelMapper: (s, _) =>
                  '${s.category}\n${(s.percent * 100).toStringAsFixed(1)} %',
              dataLabelSettings: const DataLabelSettings(
                isVisible: true,
                labelPosition: ChartDataLabelPosition.outside,
                overflowMode: OverflowMode.shift,
                connectorLineSettings: ConnectorLineSettings(
                  type: ConnectorType.curve,
                  length: '15%',
                  width: 2,
                ),
              ),
              // Nice touches
              enableTooltip: true,
              explode: true,
              explodeIndex: 0,
              radius: '50%',
            ),
          ],
        ),
      ),
      floatingActionButton: FloatingActionButton(
        child: const Icon(Icons.close),
        onPressed: () => Navigator.of(context).pop(), // 👈 closes chart screen
      ),
    );
  }
}

class _Slice {
  final String category;
  final double amount;
  final double percent;
  _Slice(this.category, this.amount, this.percent);
}
