import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Foundation notifier menggunakan pola AsyncNotifier untuk state asynchronous aplikasi
class AppInitializationNotifier extends AsyncNotifier<bool> {
  @override
  FutureOr<bool> build() async {
    // Fondasi state awal: pemeriksaan sesi dan kesiapan aplikasi
    return true;
  }
}

final appInitializationProvider =
    AsyncNotifierProvider<AppInitializationNotifier, bool>(
      AppInitializationNotifier.new,
    );
