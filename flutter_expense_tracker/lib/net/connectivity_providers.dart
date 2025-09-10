import 'dart:async';
import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Emits the current connectivity list first, then subsequent changes.
Stream<List<ConnectivityResult>> _connectivityStream() async* {
  final connectivity = Connectivity();
  final initial = await connectivity
      .checkConnectivity(); // v6+ returns List<ConnectivityResult>
  yield initial;
  yield* connectivity.onConnectivityChanged; // Stream<List<ConnectivityResult>>
}

final connectivityStreamProvider = StreamProvider<List<ConnectivityResult>>(
  (ref) => _connectivityStream(),
);

/// Simple online/offline bool derived from the list.
final isOnlineProvider = Provider<bool>((ref) {
  final asyncConn = ref.watch(connectivityStreamProvider);
  return asyncConn.maybeWhen(
    data: (results) => results.any((r) => r != ConnectivityResult.none),
    orElse: () => false,
  );
});

/// Optional: pick a single "primary" result from the list.
ConnectivityResult _choosePrimary(List<ConnectivityResult> results) {
  const priority = <ConnectivityResult>[
    ConnectivityResult.wifi,
    ConnectivityResult.mobile,
    ConnectivityResult.ethernet,
    ConnectivityResult.vpn,
    ConnectivityResult.bluetooth,
    ConnectivityResult.other,
    ConnectivityResult.none,
  ];
  for (final p in priority) {
    if (results.contains(p)) return p;
  }
  return ConnectivityResult.none;
}

final primaryConnectivityProvider = Provider<ConnectivityResult>((ref) {
  final asyncConn = ref.watch(connectivityStreamProvider);
  return asyncConn.maybeWhen(
    data: _choosePrimary,
    orElse: () => ConnectivityResult.none,
  );
});
