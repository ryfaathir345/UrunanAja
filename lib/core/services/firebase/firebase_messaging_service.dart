import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';

abstract class FirebaseMessagingService {
  Future<void> initialize();
  Future<String?> getFcmToken();
  Stream<String> get onTokenRefresh;
  Stream<String?> get onTransactionNotificationTap;
  Future<String?> getInitialTransactionId();
}

class FirebaseMessagingServiceImpl implements FirebaseMessagingService {
  final FirebaseMessaging _messaging;

  FirebaseMessagingServiceImpl({FirebaseMessaging? messaging})
    : _messaging = messaging ?? FirebaseMessaging.instance;

  static String? extractTransactionId(Map<String, dynamic> data) {
    final raw = data['txId'] ?? data['transactionId'];
    if (raw == null) return null;
    final trimmed = raw.toString().trim();
    return trimmed.isEmpty ? null : trimmed;
  }

  @override
  Future<void> initialize() async {
    try {
      final settings = await _messaging.requestPermission(
        alert: true,
        badge: true,
        sound: true,
      );
      debugPrint('Izin notifikasi FCM: ${settings.authorizationStatus}');
    } catch (e) {
      debugPrint('FirebaseMessagingService.initialize error: $e');
    }
  }

  @override
  Future<String?> getFcmToken() async {
    try {
      // ignore: deprecated_member_use
      return await _messaging.getToken();
    } catch (e) {
      debugPrint('Gagal mengambil FCM Token: $e');
      return null;
    }
  }

  @override
  // ignore: deprecated_member_use
  Stream<String> get onTokenRefresh => _messaging.onTokenRefresh;

  @override
  Stream<String?> get onTransactionNotificationTap {
    return FirebaseMessaging.onMessageOpenedApp.map(
      (message) => extractTransactionId(message.data),
    );
  }

  @override
  Future<String?> getInitialTransactionId() async {
    try {
      final initial = await _messaging.getInitialMessage();
      if (initial == null) return null;
      return extractTransactionId(initial.data);
    } catch (e) {
      debugPrint('Gagal memeriksa initial notification message: $e');
      return null;
    }
  }
}
