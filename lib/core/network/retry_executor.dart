import 'dart:async';
import 'dart:io';

import '../errors/failures.dart';

/// Exception untuk respons HTTP non-2xx agar dapat dipetakan konsisten oleh [RetryExecutor].
class HttpStatusException implements Exception {
  final int statusCode;
  final String message;

  const HttpStatusException(this.statusCode, [this.message = '']);

  @override
  String toString() => 'HttpStatusException($statusCode): $message';
}

/// Menjalankan request jaringan dengan timeout, exponential backoff retry,
/// dan pemetaan error HTTP 401/404/500 sesuai PRD P1-2 & AGENTS.md.
class RetryExecutor {
  final int maxAttempts;
  final Duration initialDelay;
  final Duration timeout;
  final Future<void> Function(Duration delay) _delay;

  const RetryExecutor({
    this.maxAttempts = 3,
    this.initialDelay = const Duration(milliseconds: 400),
    this.timeout = const Duration(seconds: 15),
    Future<void> Function(Duration delay)? delayFn,
  }) : _delay = delayFn ?? Future<void>.delayed;

  static Failure mapStatusCodeToFailure(int statusCode, [String? detail]) {
    if (statusCode == 401) {
      return const AuthFailure(
        'Sesi login berakhir (401). Silakan masuk kembali.',
      );
    }
    if (statusCode == 404) {
      return const ServerFailure('Data atau layanan tidak ditemukan (404).');
    }
    if (statusCode == 429) {
      return ServerFailure(
        (detail != null && detail.isNotEmpty)
            ? detail
            : 'Terlalu banyak permintaan. Coba lagi beberapa saat lagi.',
      );
    }
    if (statusCode >= 500) {
      return ServerFailure(
        'Server sedang mengalami gangguan ($statusCode). Coba lagi nanti.',
      );
    }
    final fallback = (detail != null && detail.isNotEmpty)
        ? detail
        : 'Permintaan gagal diproses ($statusCode).';
    return ServerFailure(fallback);
  }

  Future<T> execute<T>(
    Future<T> Function() action, {
    Future<bool> Function()? onUnauthorizedRefresh,
    bool retryOnRateLimit = true,
  }) async {
    var tokenRefreshedOnce = false;
    var attempt = 0;

    while (true) {
      attempt++;
      try {
        return await action().timeout(timeout);
      } on HttpStatusException catch (e) {
        if (e.statusCode == 401 &&
            !tokenRefreshedOnce &&
            onUnauthorizedRefresh != null) {
          tokenRefreshedOnce = true;
          final refreshed = await onUnauthorizedRefresh();
          if (refreshed) {
            attempt--;
            continue;
          }
          throw mapStatusCodeToFailure(401);
        }

        final isRetryable =
            e.statusCode >= 500 || (retryOnRateLimit && e.statusCode == 429);
        if (!isRetryable || attempt >= maxAttempts) {
          throw mapStatusCodeToFailure(e.statusCode, e.message);
        }
      } on TimeoutException {
        if (attempt >= maxAttempts) {
          throw const NetworkFailure(
            'Waktu koneksi habis. Periksa internet Anda lalu coba lagi.',
          );
        }
      } on SocketException {
        if (attempt >= maxAttempts) {
          throw const NetworkFailure(
            'Tidak ada koneksi internet. Perubahan akan disinkronkan saat online.',
          );
        }
      }

      final factor = 1 << (attempt - 1);
      await _delay(initialDelay * factor);
    }
  }
}
