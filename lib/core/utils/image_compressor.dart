import 'dart:isolate';
import 'dart:typed_data';

import 'package:image/image.dart' as img;

import '../errors/failures.dart';

/// Hasil kompresi foto struk di Isolate.
class CompressedImageResult {
  final Uint8List bytes;
  final int width;
  final int height;
  final int quality;
  final Duration elapsed;

  const CompressedImageResult({
    required this.bytes,
    required this.width,
    required this.height,
    required this.quality,
    required this.elapsed,
  });

  int get sizeInBytes => bytes.lengthInBytes;
}

/// Kompresi foto struk belanja pada background Isolate (`Isolate.run`) agar
/// tidak memblokir UI thread (anti-ANR, P0-4 & P1-3).
///
/// Spesifikasi PRD:
/// - Format akhir: JPEG (`image/jpeg`)
/// - Ukuran maksimal: 512.000 bytes (500 KB)
/// - Resolusi maksimal sisi terpanjang: 1280 px
abstract final class ImageCompressor {
  static const int maxBytes = 512000;
  static const int maxDimension = 1280;
  static const int initialQuality = 85;
  static const int minQuality = 30;
  static const int qualityStep = 10;

  static Future<CompressedImageResult> compressReceipt(
    Uint8List sourceBytes, {
    int maxSizeBytes = maxBytes,
    int maxSidePx = maxDimension,
  }) async {
    if (sourceBytes.isEmpty) {
      throw const ValidationFailure('File foto struk kosong.');
    }

    final stopwatch = Stopwatch()..start();

    final result = await Isolate.run<_IsolateCompressPayload>(
      () => _compressInIsolate(
        sourceBytes: sourceBytes,
        maxSizeBytes: maxSizeBytes,
        maxSidePx: maxSidePx,
      ),
    );

    stopwatch.stop();

    if (result.errorMessage != null) {
      throw ValidationFailure(result.errorMessage!);
    }

    return CompressedImageResult(
      bytes: result.bytes!,
      width: result.width,
      height: result.height,
      quality: result.quality,
      elapsed: stopwatch.elapsed,
    );
  }

  static _IsolateCompressPayload _compressInIsolate({
    required Uint8List sourceBytes,
    required int maxSizeBytes,
    required int maxSidePx,
  }) {
    final decoded = img.decodeImage(sourceBytes);
    if (decoded == null) {
      return const _IsolateCompressPayload(
        errorMessage: 'Berkas bukan gambar JPEG/PNG yang valid.',
      );
    }

    img.Image working = decoded;
    if (working.width > maxSidePx || working.height > maxSidePx) {
      if (working.width >= working.height) {
        working = img.copyResize(
          working,
          width: maxSidePx,
          interpolation: img.Interpolation.average,
        );
      } else {
        working = img.copyResize(
          working,
          height: maxSidePx,
          interpolation: img.Interpolation.average,
        );
      }
    }

    var quality = initialQuality;
    Uint8List encoded = Uint8List.fromList(
      img.encodeJpg(working, quality: quality),
    );

    while (encoded.lengthInBytes > maxSizeBytes && quality > minQuality) {
      quality = (quality - qualityStep).clamp(minQuality, initialQuality);
      encoded = Uint8List.fromList(img.encodeJpg(working, quality: quality));
    }

    // Jika pada kualitas minimum ukuran masih melebihi batas, perkecil dimensi bertahap
    while (encoded.lengthInBytes > maxSizeBytes &&
        working.width > 320 &&
        working.height > 320) {
      working = img.copyResize(
        working,
        width: (working.width * 0.8).round(),
        interpolation: img.Interpolation.average,
      );
      encoded = Uint8List.fromList(img.encodeJpg(working, quality: quality));
    }

    if (encoded.lengthInBytes > maxSizeBytes) {
      return const _IsolateCompressPayload(
        errorMessage: 'Ukuran foto masih melebihi 500 KB setelah kompresi. Silakan ambil foto ulang.',
      );
    }

    return _IsolateCompressPayload(
      bytes: encoded,
      width: working.width,
      height: working.height,
      quality: quality,
    );
  }
}

class _IsolateCompressPayload {
  final Uint8List? bytes;
  final int width;
  final int height;
  final int quality;
  final String? errorMessage;

  const _IsolateCompressPayload({
    this.bytes,
    this.width = 0,
    this.height = 0,
    this.quality = 0,
    this.errorMessage,
  });
}
