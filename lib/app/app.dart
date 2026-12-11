import 'dart:async';

import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/constants/app_constants.dart';
import '../core/services/firebase/firebase_providers.dart';
import '../core/theme/app_theme.dart';
import 'router/app_router.dart';
import 'router/route_constants.dart';

class UrunanAjaApp extends ConsumerStatefulWidget {
  const UrunanAjaApp({super.key});

  @override
  ConsumerState<UrunanAjaApp> createState() => _UrunanAjaAppState();
}

class _UrunanAjaAppState extends ConsumerState<UrunanAjaApp> {
  StreamSubscription<String?>? _notifTapSubscription;

  @override
  void initState() {
    super.initState();
    _setupNotificationDeepLink();
  }

  Future<void> _setupNotificationDeepLink() async {
    if (Firebase.apps.isEmpty) return;

    final messaging = ref.read(messagingServiceProvider);
    _notifTapSubscription = messaging.onTransactionNotificationTap.listen((
      txId,
    ) {
      if (txId != null && txId.isNotEmpty) {
        _openTransactionDetail(txId);
      }
    });

    final initialTxId = await messaging.getInitialTransactionId();
    if (initialTxId != null && initialTxId.isNotEmpty && mounted) {
      _openTransactionDetail(initialTxId);
    }
  }

  void _openTransactionDetail(String transactionId) {
    final router = ref.read(appRouterProvider);
    router.push(RouteConstants.expenseDetailPath(transactionId));
  }

  @override
  void dispose() {
    _notifTapSubscription?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final router = ref.watch(appRouterProvider);

    return MaterialApp.router(
      title: AppConstants.appName,
      debugShowCheckedModeBanner: false,
      theme: AppTheme.lightTheme,
      routerConfig: router,
    );
  }
}
