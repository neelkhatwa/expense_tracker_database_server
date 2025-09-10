import 'package:flutter/material.dart';
import 'package:flutter_expense_tracker/net/server_reachablity.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

class ConnectivityBanner extends ConsumerWidget {
  const ConnectivityBanner({super.key});
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final reachable = ref
        .watch(serverReachableProvider)
        .maybeWhen(data: (ok) => ok, orElse: () => false);
    if (reachable) return const SizedBox.shrink();
    return Material(
      color: Colors.red,
      child: SafeArea(
        bottom: false,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          child: const Text(
            'Can’t reach server. Changes will sync when reconnected.',
            style: TextStyle(color: Colors.white),
            textAlign: TextAlign.center,
          ),
        ),
      ),
    );
  }
}
