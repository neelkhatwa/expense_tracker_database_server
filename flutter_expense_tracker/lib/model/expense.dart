import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

final formatter = DateFormat.yMd();

class Expense {
  final String id;
  final double amount;
  final String title;
  final Category category;
  final DateTime date;
  final int updatedAt;

  Expense({
    required this.id,
    required this.amount,
    required this.title,
    required this.category,
    required this.date,
    required this.updatedAt,
  });

  String get formattedDate => formatter.format(date);

  Expense copyWith({
    String? id,
    double? amount,
    String? title,
    Category? category,
    DateTime? date,
    int? updatedAt,
  }) {
    return Expense(
      id: id ?? this.id,
      amount: amount ?? this.amount,
      title: title ?? this.title,
      category: category ?? this.category,
      date: date ?? this.date,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  /// Map for SQLite
  Map<String, Object?> toDbMap() => {
    'id': id,
    'amount': amount,
    'title': title,
    'category': category.name, // store enum as text
    'date_epoch_ms': date.millisecondsSinceEpoch,
    'updated_at': updatedAt,
  };

  /// Factory for SQLite row -> model
  factory Expense.fromDbMap(Map<String, Object?> m) => Expense(
    id: m['id'] as String,
    amount: (m['amount'] as num).toDouble(),
    title: m['title'] as String,
    category: Category.values.firstWhere(
      (c) => c.name == (m['category'] as String),
    ),
    date: DateTime.fromMillisecondsSinceEpoch(m['date_epoch_ms'] as int),
    updatedAt: (m['updated_at'] as num).toInt(),
  );
}

enum Category { food, travel, work, beauty, leisure, medicine }

const categoryIcons = {
  Category.food: Icons.lunch_dining,
  Category.leisure: Icons.movie,
  Category.travel: Icons.flight_takeoff,
  Category.work: Icons.work,
  Category.beauty: Icons.palette,
  Category.medicine: Icons.medication_sharp,
};
