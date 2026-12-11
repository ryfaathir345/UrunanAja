import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:urunanaja/core/errors/failures.dart';
import 'package:urunanaja/core/network/retry_executor.dart';
import 'package:urunanaja/core/network/urunan_api_client.dart';

void main() {
  group('DTO Serialization & UrunanApiClient (P1-1 & P1-2)', () {
    test(
      'DTO fromJson dan toJson konsisten untuk Health, UserMe, BalanceSummary',
      () {
        final health = HealthStatusDto.fromJson({
          'status': 'ok',
          'region': 'asia-southeast2',
          'timestamp': '2026-12-11T04:00:00Z',
        });
        expect(health.toJson()['region'], 'asia-southeast2');

        final user = UserMeDto.fromJson({
          'uid': 'u_bima',
          'displayName': 'Bima',
          'email': 'bima@test.com',
          'phone': '+6281234567890',
          'householdId': 'kos_1',
        });
        expect(user.toJson()['phone'], '+6281234567890');

        final balance = BalanceSummaryDto.fromJson({
          'householdId': 'kos_1',
          'totalOwed': 25000,
          'totalReceivable': 75000,
          'owed': [
            {
              'debtId': 'tx1_u_bima',
              'transactionId': 'tx1',
              'fromUid': 'u_bima',
              'toUid': 'u_dinda',
              'amount': 25000,
              'status': 'belum_bayar',
            },
          ],
          'receivable': const [],
        });
        expect(balance.totalOwed, 25000);
        expect(balance.owed.single.debtId, 'tx1_u_bima');
        expect(balance.toJson()['totalReceivable'], 75000);
      },
    );

    test('getHealth bekerja tanpa token Authorization', () async {
      final mockClient = MockClient((req) async {
        expect(req.url.toString(), 'https://api.test/v1/health');
        expect(req.headers.containsKey('Authorization'), isFalse);
        return http.Response(
          jsonEncode({
            'status': 'ok',
            'region': 'asia-southeast2',
            'timestamp': '2026-12-11T04:00:00Z',
          }),
          200,
        );
      });

      final api = UrunanApiClient(
        baseUrl: 'https://api.test',
        httpClient: mockClient,
        fetchIdToken: ({bool forceRefresh = false}) async => null,
      );

      final result = await api.getHealth();
      expect(result.status, 'ok');
      expect(result.region, 'asia-southeast2');
    });

    test('HTTP 401 memicu refresh token 1x lalu berhasil saat retry', () async {
      var attempt = 0;
      var refreshCount = 0;
      final mockClient = MockClient((req) async {
        attempt++;
        if (attempt == 1) {
          expect(req.headers['Authorization'], 'Bearer old-token');
          return http.Response(
            jsonEncode({
              'error': {'code': 'UNAUTHORIZED', 'message': 'Expired'},
            }),
            401,
          );
        }
        expect(req.headers['Authorization'], 'Bearer fresh-token');
        return http.Response(
          jsonEncode({
            'householdId': 'kos_1',
            'totalOwed': 0,
            'totalReceivable': 50000,
            'owed': const [],
            'receivable': const [],
          }),
          200,
        );
      });

      final api = UrunanApiClient(
        baseUrl: 'https://api.test',
        httpClient: mockClient,
        fetchIdToken: ({bool forceRefresh = false}) async {
          if (forceRefresh) {
            refreshCount++;
            return 'fresh-token';
          }
          return 'old-token';
        },
        retryExecutor: RetryExecutor(
          initialDelay: Duration.zero,
          delayFn: (_) async {},
        ),
      );

      final balance = await api.getHouseholdBalanceMe('kos_1');
      expect(attempt, 2);
      expect(refreshCount, 1);
      expect(balance.totalReceivable, 50000);
    });

    test('HTTP 404 dan 500 dipetakan menjadi ServerFailure ramah', () async {
      final notFoundClient = MockClient(
        (_) async => http.Response(
          jsonEncode({
            'error': {'code': 'NOT_FOUND', 'message': 'Missing'},
          }),
          404,
        ),
      );
      final api404 = UrunanApiClient(
        baseUrl: 'https://api.test',
        httpClient: notFoundClient,
        fetchIdToken: ({bool forceRefresh = false}) async => 'jwt',
      );
      await expectLater(api404.getUserMe, throwsA(isA<ServerFailure>()));

      var serverCalls = 0;
      final serverErrClient = MockClient((_) async {
        serverCalls++;
        return http.Response(
          jsonEncode({
            'error': {'code': 'INTERNAL', 'message': 'Boom'},
          }),
          500,
        );
      });
      final api500 = UrunanApiClient(
        baseUrl: 'https://api.test',
        httpClient: serverErrClient,
        fetchIdToken: ({bool forceRefresh = false}) async => 'jwt',
        retryExecutor: RetryExecutor(
          maxAttempts: 3,
          initialDelay: Duration.zero,
          delayFn: (_) async {},
        ),
      );
      await expectLater(api500.getUserMe, throwsA(isA<ServerFailure>()));
      expect(serverCalls, 3);
    });

    test('sendDebtNudge mengirim POST dan langsung meneruskan pesan HTTP 429 tanpa retry berulang', () async {
      var calls = 0;
      final rateLimitClient = MockClient((req) async {
        calls++;
        expect(req.method, 'POST');
        expect(
          req.url.toString(),
          'https://api.test/v1/households/kos_1/debts/tx1_u_dinda/nudge',
        );
        return http.Response(
          jsonEncode({
            'error': {
              'code': 'RATE_LIMITED',
              'message':
                  'Pengingat sudah dikirim hari ini, mohon tunggu sebentar.',
            },
          }),
          429,
        );
      });

      final api429 = UrunanApiClient(
        baseUrl: 'https://api.test',
        httpClient: rateLimitClient,
        fetchIdToken: ({bool forceRefresh = false}) async => 'jwt',
        retryExecutor: RetryExecutor(
          maxAttempts: 3,
          initialDelay: Duration.zero,
          delayFn: (_) async {},
        ),
      );

      await expectLater(
        () => api429.sendDebtNudge(householdId: 'kos_1', debtId: 'tx1_u_dinda'),
        throwsA(
          isA<ServerFailure>().having(
            (f) => f.message,
            'message',
            'Pengingat sudah dikirim hari ini, mohon tunggu sebentar.',
          ),
        ),
      );
      expect(calls, 1);
    });
  });
}
