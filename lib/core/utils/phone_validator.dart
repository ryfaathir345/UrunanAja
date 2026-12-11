import '../errors/failures.dart';

/// Utilitas validasi dan normalisasi nomor telepon Indonesia (`08...` atau `+628...`)
/// sesuai PRD Bab 6.G & AGENTS.md untuk penagihan WhatsApp, SMS, dan Telepon.
abstract final class PhoneValidator {
  static final RegExp _normalizedPattern = RegExp(r'^\+628[0-9]{7,12}$');

  /// Membersihkan spasi/tanda hubung lalu menormalisasi ke format `+628...`.
  /// Mengembalikan null jika kosong atau tidak valid.
  static String? normalizeIndonesianPhone(String? raw) {
    if (raw == null) return null;
    final cleaned = raw.trim().replaceAll(RegExp(r'[\s\-\(\)]'), '');
    if (cleaned.isEmpty) return null;

    final String candidate;
    if (cleaned.startsWith('+62')) {
      candidate = cleaned;
    } else if (cleaned.startsWith('62')) {
      candidate = '+$cleaned';
    } else if (cleaned.startsWith('08')) {
      candidate = '+62${cleaned.substring(1)}';
    } else {
      return null;
    }

    return _normalizedPattern.hasMatch(candidate) ? candidate : null;
  }

  /// Validasi ketat dan mengembalikan nomor ternormalisasi `+628...`,
  /// atau melempar [ValidationFailure] jika kosong / format tidak sesuai.
  static String validateAndNormalize(String? raw) {
    if (raw == null || raw.trim().isEmpty) {
      throw const ValidationFailure('Nomor telepon belum tersedia.');
    }
    final normalized = normalizeIndonesianPhone(raw);
    if (normalized == null) {
      throw const ValidationFailure(
        'Format nomor telepon tidak valid. Gunakan awalan 08 atau +628 (9-14 digit).',
      );
    }
    return normalized;
  }

  /// Mengubah format `+628...` menjadi `628...` untuk tautan `https://wa.me/...`.
  static String toWhatsAppDigits(String normalizedPlus62) {
    return normalizedPlus62.startsWith('+')
        ? normalizedPlus62.substring(1)
        : normalizedPlus62;
  }
}
