import 'dart:async';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:urunanaja/core/errors/failures.dart';
import 'package:urunanaja/core/network/retry_executor.dart';

void main() {
  group('RetryExecutor (P1-2)', () {
    test('melakukan exponential backoff saat 500 lalu berhasil pada percobaan ke-3', () async {
      final recordedDelays = <Duration>[];
      var attempts = 0;
      final executor = RetryExecutor(
        maxAttempts: 3,
        initialDelay: const Duration(milliseconds: 200),
        delayFn: (delay) async => recordedDelays.add(delay),
      );

      final result = await executor.execute(() async {
        attempts++;
        if (attempts < 3) {
          throw const HttpStatusException(500, 'Internal error');
        }
        return 'ok';
      });

      expect(result, 'ok');
      expect(attempts, 3);
      expect(recordedDelays, const [
        Duration(milliseconds: 200),
        Duration(milliseconds: 400),
      ]);
    });

    test('mengulang 1x saat HTTP 401 setelah refresh token sukses', () async {
      var attempts = 0;
      var refreshCalled = 0;
      const executor = RetryExecutor(maxAttempts: 3);

      final result = await executor.execute(
        () async {
          attempts++;
          if (attempts == 1) {
            throw const HttpStatusException(401, 'Expired');
          }
          return 'refreshed-ok';
        },
        onUnauthorizedRefresh: () async {
          refreshCalled++;
          return true;
        },
      );

      expect(result, 'refreshed-ok');
      expect(attempts, 2);
      expect(refreshCalled, 1);
    });

    test(
      'memetakan HTTP 401, 404, 500, Timeout, dan SocketException ke Failure',
      () async {
        final executor = RetryExecutor(
          maxAttempts: 2,
          initialDelay: Duration.zero,
          delayFn: (_) async {},
        );

        await expectLater(
          () => executor.execute(
            () async => throw const HttpStatusException(401),
          ),
          throwsA(isA<AuthFailure>()),
        );
        await expectLater(
          () => executor.execute(
            () async => throw const HttpStatusException(404),
          ),
          throwsA(
            isA<ServerFailure>().having(
              (f) => f.message,
              'msg',
              contains('404'),
            ),
          ),
        );
        await expectLater(
          () => executor.execute(
            () async => throw const HttpStatusException(500),
          ),
          throwsA(
            isA<ServerFailure>().having(
              (f) => f.message,
              'msg',
              contains('500'),
            ),
          ),
        );
        await expectLater(
          () => executor.execute(() async => throw TimeoutException('timeout')),
          throwsA(isA<NetworkFailure>()),
        );
        await expectLater(
          () => executor.execute(
            () async => throw const SocketException('offline'),
          ),
          throwsA(isA<NetworkFailure>()),
        );
      },
    );
  });
}
