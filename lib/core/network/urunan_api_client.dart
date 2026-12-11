import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:http/http.dart' as http;

import '../../firebase_options.dart';
import '../config/firebase_config.dart';
import '../errors/failures.dart';
import '../services/firebase/firebase_providers.dart';
import 'retry_executor.dart';

class HealthStatusDto {
  final String status;
  final String region;
  final String timestamp;

  const HealthStatusDto({
    required this.status,
    required this.region,
    required this.timestamp,
  });

  factory HealthStatusDto.fromJson(Map<String, dynamic> json) {
    return HealthStatusDto(
      status: json['status'] as String? ?? 'unknown',
      region: json['region'] as String? ?? 'asia-southeast2',
      timestamp: json['timestamp'] as String? ?? '',
    );
  }

  Map<String, dynamic> toJson() => {
    'status': status,
    'region': region,
    'timestamp': timestamp,
  };
}

class UserMeDto {
  final String uid;
  final String displayName;
  final String email;
  final String? phone;
  final String? householdId;

  const UserMeDto({
    required this.uid,
    required this.displayName,
    required this.email,
    this.phone,
    this.householdId,
  });

  factory UserMeDto.fromJson(Map<String, dynamic> json) {
    return UserMeDto(
      uid: json['uid'] as String? ?? '',
      displayName: json['displayName'] as String? ?? '',
      email: json['email'] as String? ?? '',
      phone: json['phone'] as String?,
      householdId: json['householdId'] as String?,
    );
  }

  Map<String, dynamic> toJson() => {
    'uid': uid,
    'displayName': displayName,
    'email': email,
    'phone': phone,
    'householdId': householdId,
  };
}

class DebtItemDto {
  final String debtId;
  final String transactionId;
  final String fromUid;
  final String toUid;
  final int amount;
  final String status;

  const DebtItemDto({
    required this.debtId,
    required this.transactionId,
    required this.fromUid,
    required this.toUid,
    required this.amount,
    required this.status,
  });

  factory DebtItemDto.fromJson(Map<String, dynamic> json) {
    final rawAmount = json['amount'];
    return DebtItemDto(
      debtId: json['debtId'] as String? ?? '',
      transactionId: json['transactionId'] as String? ?? '',
      fromUid: json['fromUid'] as String? ?? '',
      toUid: json['toUid'] as String? ?? '',
      amount: rawAmount is int ? rawAmount : (rawAmount as num?)?.toInt() ?? 0,
      status: json['status'] as String? ?? 'belum_bayar',
    );
  }

  Map<String, dynamic> toJson() => {
    'debtId': debtId,
    'transactionId': transactionId,
    'fromUid': fromUid,
    'toUid': toUid,
    'amount': amount,
    'status': status,
  };
}

class BalanceSummaryDto {
  final String householdId;
  final int totalOwed;
  final int totalReceivable;
  final List<DebtItemDto> owed;
  final List<DebtItemDto> receivable;

  const BalanceSummaryDto({
    required this.householdId,
    required this.totalOwed,
    required this.totalReceivable,
    required this.owed,
    required this.receivable,
  });

  factory BalanceSummaryDto.fromJson(Map<String, dynamic> json) {
    final rawOwed = json['owed'] as List<dynamic>? ?? const [];
    final rawReceivable = json['receivable'] as List<dynamic>? ?? const [];
    final rawTotalOwed = json['totalOwed'];
    final rawTotalReceivable = json['totalReceivable'];

    return BalanceSummaryDto(
      householdId: json['householdId'] as String? ?? '',
      totalOwed: rawTotalOwed is int
          ? rawTotalOwed
          : (rawTotalOwed as num?)?.toInt() ?? 0,
      totalReceivable: rawTotalReceivable is int
          ? rawTotalReceivable
          : (rawTotalReceivable as num?)?.toInt() ?? 0,
      owed: rawOwed
          .whereType<Map<String, dynamic>>()
          .map(DebtItemDto.fromJson)
          .toList(),
      receivable: rawReceivable
          .whereType<Map<String, dynamic>>()
          .map(DebtItemDto.fromJson)
          .toList(),
    );
  }

  Map<String, dynamic> toJson() => {
    'householdId': householdId,
    'totalOwed': totalOwed,
    'totalReceivable': totalReceivable,
    'owed': owed.map((e) => e.toJson()).toList(),
    'receivable': receivable.map((e) => e.toJson()).toList(),
  };
}

typedef IdTokenFetcher = Future<String?> Function({bool forceRefresh});

/// Klien REST API Cloud Functions UrunanAja (PRD P1-1 & P1-2) dengan DTO eksplisit,
/// token JWT Firebase (refresh 1x saat 401), timeout, dan retry exponential backoff.
class UrunanApiClient {
  final String baseUrl;
  final http.Client _httpClient;
  final IdTokenFetcher _fetchIdToken;
  final RetryExecutor _retryExecutor;

  UrunanApiClient({
    required this.baseUrl,
    required http.Client httpClient,
    required IdTokenFetcher fetchIdToken,
    RetryExecutor retryExecutor = const RetryExecutor(),
  }) : _httpClient = httpClient,
       _fetchIdToken = fetchIdToken,
       _retryExecutor = retryExecutor;

  Uri _buildUri(String path) {
    final normalizedBase = baseUrl.endsWith('/')
        ? baseUrl.substring(0, baseUrl.length - 1)
        : baseUrl;
    final normalizedPath = path.startsWith('/') ? path : '/$path';
    return Uri.parse('$normalizedBase$normalizedPath');
  }

  Future<HealthStatusDto> getHealth() async {
    final json = await _sendJsonRequest(
      method: 'GET',
      path: '/v1/health',
      requiresAuth: false,
    );
    return HealthStatusDto.fromJson(json);
  }

  Future<UserMeDto> getUserMe() async {
    final json = await _sendJsonRequest(method: 'GET', path: '/v1/users/me');
    return UserMeDto.fromJson(json);
  }

  Future<void> putFcmToken(String token) async {
    await _sendJsonRequest(
      method: 'PUT',
      path: '/v1/users/me/fcm-token',
      body: {'token': token},
    );
  }

  Future<BalanceSummaryDto> getHouseholdBalanceMe(String householdId) async {
    final json = await _sendJsonRequest(
      method: 'GET',
      path: '/v1/households/${Uri.encodeComponent(householdId)}/balances/me',
    );
    return BalanceSummaryDto.fromJson(json);
  }

  /// Mengirim nudge manual maksimal 1x per 24 jam (PRD P2-3 & DEC-025).
  Future<DateTime> sendDebtNudge({
    required String householdId,
    required String debtId,
  }) async {
    final json = await _sendJsonRequest(
      method: 'POST',
      path:
          '/v1/households/${Uri.encodeComponent(householdId)}/debts/${Uri.encodeComponent(debtId)}/nudge',
      retryOnRateLimit: false,
    );
    final rawSentAt = json['sentAt'] as String?;
    return (rawSentAt != null ? DateTime.tryParse(rawSentAt) : null) ??
        DateTime.now();
  }

  Future<Map<String, dynamic>> _sendJsonRequest({
    required String method,
    required String path,
    bool requiresAuth = true,
    bool retryOnRateLimit = true,
    Map<String, dynamic>? body,
  }) async {
    String? currentToken;
    if (requiresAuth) {
      currentToken = await _fetchIdToken(forceRefresh: false);
      if (currentToken == null || currentToken.isEmpty) {
        throw const AuthFailure(
          'Sesi login belum tersedia. Silakan masuk terlebih dahulu.',
        );
      }
    }

    return _retryExecutor.execute<Map<String, dynamic>>(
      () async {
        final uri = _buildUri(path);
        final headers = <String, String>{
          'Content-Type': 'application/json',
          if (currentToken != null) 'Authorization': 'Bearer $currentToken',
        };

        late final http.Response response;
        switch (method) {
          case 'GET':
            response = await _httpClient.get(uri, headers: headers);
          case 'PUT':
            response = await _httpClient.put(
              uri,
              headers: headers,
              body: jsonEncode(body ?? const <String, dynamic>{}),
            );
          case 'POST':
            response = await _httpClient.post(
              uri,
              headers: headers,
              body: jsonEncode(body ?? const <String, dynamic>{}),
            );
          default:
            throw ServerFailure('Metode HTTP $method tidak didukung.');
        }

        final decoded = response.body.isNotEmpty
            ? jsonDecode(response.body) as Map<String, dynamic>
            : <String, dynamic>{};

        if (response.statusCode >= 200 && response.statusCode < 300) {
          return decoded;
        }

        final errorObj = decoded['error'] as Map<String, dynamic>?;
        final message = errorObj?['message'] as String? ?? '';
        throw HttpStatusException(response.statusCode, message);
      },
      retryOnRateLimit: retryOnRateLimit,
      onUnauthorizedRefresh: requiresAuth
          ? () async {
              final refreshed = await _fetchIdToken(forceRefresh: true);
              if (refreshed == null || refreshed.isEmpty) {
                return false;
              }
              currentToken = refreshed;
              return true;
            }
          : null,
    );
  }
}

final httpClientProvider = Provider<http.Client>((ref) {
  final client = http.Client();
  ref.onDispose(client.close);
  return client;
});

final urunanApiClientProvider = Provider<UrunanApiClient>((ref) {
  final auth = ref.watch(firebaseAuthProvider);
  final projectId = DefaultFirebaseOptions.currentPlatform.projectId;
  final baseUrl = FirebaseConfig.useEmulator
      ? 'http://${FirebaseConfig.emulatorHost}:${FirebaseConfig.functionsPort}/$projectId/${FirebaseConfig.functionsRegion}/api'
      : 'https://${FirebaseConfig.functionsRegion}-$projectId.cloudfunctions.net/api';

  return UrunanApiClient(
    baseUrl: baseUrl,
    httpClient: ref.watch(httpClientProvider),
    fetchIdToken: ({bool forceRefresh = false}) async {
      return auth.currentUser?.getIdToken(forceRefresh);
    },
  );
});
