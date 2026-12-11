import 'dart:async';

import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

abstract class NetworkStatusService {
  Future<bool> checkIsOnline();
  Stream<bool> watchIsOnline();
}

class ConnectivityNetworkStatusService implements NetworkStatusService {
  final Connectivity _connectivity;

  ConnectivityNetworkStatusService({Connectivity? connectivity})
    : _connectivity = connectivity ?? Connectivity();

  bool _hasConnection(List<ConnectivityResult> results) {
    if (results.isEmpty) return false;
    return results.any((r) => r != ConnectivityResult.none);
  }

  @override
  Future<bool> checkIsOnline() async {
    try {
      final results = await _connectivity.checkConnectivity();
      return _hasConnection(results);
    } on MissingPluginException {
      return true;
    } on PlatformException {
      return true;
    } catch (_) {
      return true;
    }
  }

  @override
  Stream<bool> watchIsOnline() async* {
    yield await checkIsOnline();
    try {
      yield* _connectivity.onConnectivityChanged.map(_hasConnection).distinct();
    } on MissingPluginException {
      // Lingkungan test widget tanpa platform channel tetap dianggap online
    } on PlatformException {
      // Abaikan error platform dan pertahankan status terakhir
    }
  }
}

final networkStatusServiceProvider = Provider<NetworkStatusService>((ref) {
  return ConnectivityNetworkStatusService();
});

final isOnlineProvider = StreamProvider<bool>((ref) {
  return ref.watch(networkStatusServiceProvider).watchIsOnline();
});
