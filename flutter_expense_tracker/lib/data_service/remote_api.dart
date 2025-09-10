// lib/data/remote_api.dart
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:flutter_expense_tracker/model/expense.dart';

class RemoteApi {
  RemoteApi({String? baseUrl, http.Client? client})
    : baseUrl = baseUrl ?? 'http://10.0.2.2:3000', // Android emulator,
      _client = client ?? http.Client();

  final String baseUrl;
  final http.Client _client;

  Uri _u(String path) => Uri.parse('$baseUrl$path');

  Map<String, String> get _jsonHeaders => {'Content-Type': 'application/json'};

  void dispose() => _client.close();

  // -------- Endpoints --------

  Future<List<Expense>> fetchExpenses() async {
    final res = await _client.get(_u('/expenses'));
    _check(res, 200);
    final list = jsonDecode(res.body) as List;

    debugPrint(
      '-----------------------------------------GET ${_u('/expenses')}',
    );
    debugPrint(
      '------------------------------RES ${res.statusCode} ${res.body}',
    );

    return list
        .map<Expense>((m) => _fromJson(m as Map<String, dynamic>))
        .toList();
  }

  Future<Expense> create(Expense e) async {
    final url = _u('/expenses');
    final body = jsonEncode(_toJson(e));
    // DEBUG
    // ignore: avoid_print
    print('POST $url body=$body');

    final res = await _client.post(url, headers: _jsonHeaders, body: body);

    // DEBUG
    // ignore: avoid_print
    print('RES ${res.statusCode} ${res.body}');

    _check(res, 201, alt: 200);
    return _fromJson(jsonDecode(res.body) as Map<String, dynamic>);
  }

  Future<Expense> update(Expense e) async {
    final res = await _client.put(
      _u('/expenses/${e.id}'),
      headers: _jsonHeaders,
      body: jsonEncode(_toJson(e)),
    );
    _check(res, 200);
    return _fromJson(jsonDecode(res.body) as Map<String, dynamic>);
  }

  Future<void> delete(String id) async {
    final res = await _client.delete(_u('/expenses/$id'));
    _check(res, 204, alt: 200);
  }

  // -------- Mapping --------

  /// Accepts either:
  /// - our canonical wire format (shown in _toJson), or
  /// - slight variations (completed as 0/1, date as ISO string).
  Expense _fromJson(Map<String, dynamic> m) {
    final date = m['date_epoch_ms'] is int
        ? DateTime.fromMillisecondsSinceEpoch(m['date_epoch_ms'] as int)
        : (m['date'] != null
              ? DateTime.parse(m['date'] as String)
              : DateTime.fromMillisecondsSinceEpoch(0));

    // ⚠️ Be tolerant to server text
    final catStr = (m['category'] as String?)?.toLowerCase().trim() ?? '';
    final category = Category.values.firstWhere(
      (c) => c.name.toLowerCase() == catStr,
      orElse: () => Category.values.first, // fallback (e.g., Category.food)
    );

    return Expense(
      id: m['id'] as String,
      amount: (m['amount'] as num).toDouble(),
      title: m['title'] as String,
      category: category,
      date: date,
      updatedAt: (m['updated_at'] as num).toInt(),
    );
  }

  /// Wire format sent to the backend.
  Map<String, dynamic> _toJson(Expense e) => {
    'id': e.id,
    'amount': e.amount,
    'title': e.title,
    'category': e.category.name,
    'date_epoch_ms': e.date.millisecondsSinceEpoch,
    'updated_at': e.updatedAt,
  };

  // -------- Error handling --------

  void _check(http.Response r, int expected, {int? alt}) {
    if (r.statusCode != expected && r.statusCode != alt) {
      throw RemoteApiException(
        'HTTP ${r.statusCode}: ${r.request?.method} ${r.request?.url}\n${r.body}',
      );
    }
  }
}

class RemoteApiException implements Exception {
  final String message;
  RemoteApiException(this.message);
  @override
  String toString() => 'RemoteApiException: $message';
}
