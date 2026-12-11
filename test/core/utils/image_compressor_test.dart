import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img;
import 'package:urunanaja/core/errors/failures.dart';
import 'package:urunanaja/core/utils/image_compressor.dart';

void main() {
  group('ImageCompressor — Async Isolate Anti-ANR (P0-4 & P1-3)', () {
    test('TC-RCP-01: Mengompresi gambar besar di Isolate.run menjadi <= 500 KB & <= 1280 px', () async {
      // Buat gambar sintetis 1600x1200 PNG untuk menguji resize + kompresi JPEG
      final largeImage = img.Image(width: 1600, height: 1200);
      img.fill(largeImage, color: img.ColorRgb8(13, 148, 136));
      final sourceBytes = Uint8List.fromList(img.encodePng(largeImage));

      final result = await ImageCompressor.compressReceipt(sourceBytes);

      expect(result.sizeInBytes, lessThanOrEqualTo(ImageCompressor.maxBytes));
      expect(result.width, lessThanOrEqualTo(ImageCompressor.maxDimension));
      expect(result.height, lessThanOrEqualTo(ImageCompressor.maxDimension));
      // Verifikasi magic bytes JPEG (FF D8)
      expect(result.bytes[0], 0xFF);
      expect(result.bytes[1], 0xD8);
    });

    test('TC-RCP-NEG: File kosong atau bukan gambar ditolak dengan ramah', () {
      expect(
        () => ImageCompressor.compressReceipt(Uint8List(0)),
        throwsA(isA<ValidationFailure>()),
      );

      expect(
        () => ImageCompressor.compressReceipt(
          Uint8List.fromList('bukan-gambar-valid'.codeUnits),
        ),
        throwsA(isA<ValidationFailure>()),
      );
    });
  });
}
