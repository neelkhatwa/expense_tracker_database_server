// lib/net/server_reachability.dart
import 'dart:async';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:http/http.dart' as http;

const _base = 'http://10.0.2.2:3000'; // your Node server
final serverReachableProvider = StreamProvider.autoDispose<bool>((ref) async* {
  final client = http.Client();
  ref.onDispose(client.close);

  while (true) {
    try {
      final res = await client
          .get(Uri.parse('$_base/expenses'))
          .timeout(const Duration(seconds: 3));
      yield res.statusCode == 200;
    } catch (_) {
      yield false;
    }
    await Future.delayed(const Duration(seconds: 5));
  }
});
