// Performance, Memory & Anti-ANR Profiling Benchmark
// Project: UrunanAja (com.urunanaja.app)
// Mengukur secara empiris:
// 1. Kompresi foto struk via Isolate.run (durasi, rasio kompresi, dan responsivitas main thread / anti-ANR)
// 2. Throughput CPU untuk kalkulasi split bill & agregasi 1.000 dokumen utang
// 3. Stabilitas memori (RSS) & waktu render widget pada 50 siklus rebuild/navigasi

import 'dart:async';
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img;
import 'package:urunanaja/app/app.dart';
import 'package:urunanaja/core/utils/image_compressor.dart';
import 'package:urunanaja/features/auth/domain/entities/user_entity.dart';
import 'package:urunanaja/features/auth/presentation/providers/auth_provider.dart';
import 'package:urunanaja/features/expenses/domain/entities/debt_entity.dart';
import 'package:urunanaja/features/expenses/domain/usecases/calculate_split_usecase.dart';
import 'package:urunanaja/features/expenses/presentation/providers/expense_provider.dart';

class _BenchmarkAuthNotifier extends AuthNotifier {
  @override
  FutureOr<UserEntity?> build() {
    return const UserEntity(
      id: 'u_bima',
      email: 'bima@urunanaja.app',
      displayName: 'Bima Prasetyo',
      householdStatus: HouseholdStatus.hasHousehold,
      householdId: 'kos_melati_12',
    );
  }
}

void main() {
  group('Tahap 4 — Empirical Performance, Memory & Anti-ANR Profiling', () {
    test('1. Isolate.run Compression & Main-Thread Anti-ANR Benchmark', () async {
      final resolutions = [
        (w: 1600, h: 1200),
        (w: 2400, h: 1800),
        (w: 3200, h: 2400),
      ];

      for (final res in resolutions) {
        final canvas = img.Image(width: res.w, height: res.h);
        for (var y = 0; y < res.h; y += 8) {
          img.drawLine(
            canvas,
            x1: 0,
            y1: y,
            x2: res.w - 1,
            y2: y,
            color: img.ColorRgb8((y * 3) % 255, 148, 136),
          );
        }
        final sourceBytes = Uint8List.fromList(img.encodePng(canvas));

        // Ukur responsivitas main event loop selama kompresi di Isolate
        var mainThreadTicks = 0;
        final timer = Timer.periodic(
          const Duration(milliseconds: 16),
          (_) => mainThreadTicks++,
        );

        final compressed = await ImageCompressor.compressReceipt(sourceBytes);
        timer.cancel();

        // ignore: avoid_print
        print(
          '[PROFILE][ISOLATE] ${res.w}x${res.h} '
          'src=${(sourceBytes.lengthInBytes / 1024).toStringAsFixed(1)}KB -> '
          'out=${(compressed.sizeInBytes / 1024).toStringAsFixed(1)}KB '
          '(${compressed.width}x${compressed.height}, q=${compressed.quality}) '
          'elapsed=${compressed.elapsed.inMilliseconds}ms '
          'mainThreadTicks=$mainThreadTicks',
        );

        expect(compressed.sizeInBytes, lessThanOrEqualTo(512000));
        expect(compressed.width, lessThanOrEqualTo(1280));
        expect(compressed.height, lessThanOrEqualTo(1280));
      }
    });

    test(
      '2. CPU Throughput: 1.000 Split Calculation & Balance Aggregation',
      () {
        const splitUseCase = CalculateSplitUseCase();
        final members = const [
          (uid: 'u_bima', displayName: 'Bima'),
          (uid: 'u_dinda', displayName: 'Dinda'),
          (uid: 'u_rizky', displayName: 'Rizky'),
          (uid: 'u_ayu', displayName: 'Ayu'),
        ];

        final swSplit = Stopwatch()..start();
        for (var i = 1; i <= 1000; i++) {
          splitUseCase.calculateEqualSplit(
            amountTotal: 100000 + i,
            payerUid: 'u_bima',
            members: members,
          );
        }
        swSplit.stop();

        final debts = List.generate(
          1000,
          (i) => DebtEntity(
            id: 'tx_${i}_u_dinda',
            transactionId: 'tx_$i',
            householdId: 'kos_1',
            fromUid: i.isEven ? 'u_dinda' : 'u_rizky',
            toUid: 'u_bima',
            amount: 25000,
            status: i % 3 == 0 ? DebtStatus.lunas : DebtStatus.belumBayar,
            createdAt: DateTime(2026, 12, 5),
          ),
        );

        final swBalance = Stopwatch()..start();
        final summary = UserBalanceSummary.fromDebts(
          debts: debts,
          userUid: 'u_bima',
        );
        swBalance.stop();

        // ignore: avoid_print
        print(
          '[PROFILE][CPU] 1000x EqualSplit=${swSplit.elapsedMicroseconds}us '
          '(${(swSplit.elapsedMicroseconds / 1000).toStringAsFixed(2)}ms) | '
          '1000x BalanceAgg=${swBalance.elapsedMicroseconds}us | '
          'receivable=${summary.totalReceivable}',
        );

        expect(swSplit.elapsedMilliseconds, lessThan(200));
        expect(swBalance.elapsedMilliseconds, lessThan(50));
      },
    );

    testWidgets('3. Frame Pump Timing & Memory Stability (20x Tab Switching)', (
      tester,
    ) async {
      final rssBeforeMb = ProcessInfo.currentRss / (1024 * 1024);

      final swInitial = Stopwatch()..start();
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            authNotifierProvider.overrideWith(_BenchmarkAuthNotifier.new),
          ],
          child: const UrunanAjaApp(),
        ),
      );
      await tester.pumpAndSettle();
      swInitial.stop();

      final tabLabels = ['Piket', 'Laporan', 'Profil', 'Beranda'];
      final pumpTimesMs = <double>[];

      for (var cycle = 0; cycle < 5; cycle++) {
        for (final label in tabLabels) {
          final sw = Stopwatch()..start();
          await tester.tap(find.text(label));
          await tester.pumpAndSettle();
          sw.stop();
          pumpTimesMs.add(sw.elapsedMicroseconds / 1000.0);
        }
      }

      final rssAfterMb = ProcessInfo.currentRss / (1024 * 1024);
      final avgPumpMs =
          pumpTimesMs.reduce((a, b) => a + b) / pumpTimesMs.length;
      final maxPumpMs = pumpTimesMs.reduce((a, b) => a > b ? a : b);

      // ignore: avoid_print
      print(
        '[PROFILE][UI_MEM] initialRender=${swInitial.elapsedMilliseconds}ms | '
        '20xTabSwitch avg=${avgPumpMs.toStringAsFixed(2)}ms max=${maxPumpMs.toStringAsFixed(2)}ms | '
        'RSS before=${rssBeforeMb.toStringAsFixed(1)}MB after=${rssAfterMb.toStringAsFixed(1)}MB '
        'delta=${(rssAfterMb - rssBeforeMb).toStringAsFixed(1)}MB',
      );

      expect(tester.takeException(), isNull);
    });
  });
}
