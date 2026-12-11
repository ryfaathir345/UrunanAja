/// Utilitas pemformatan nominal Rupiah penuh sesuai PRD & DESIGN.md (`Rp 125.000`).
/// Nominal wajib integer rupiah (dilarang menggunakan double untuk uang).
abstract final class CurrencyFormatter {
  static String formatRupiah(int amount, {bool includePrefix = true}) {
    final isNegative = amount < 0;
    final digits = amount.abs().toString();
    final buffer = StringBuffer();

    for (var i = 0; i < digits.length; i++) {
      final reverseIndex = digits.length - i;
      buffer.write(digits[i]);
      if (reverseIndex > 1 && reverseIndex % 3 == 1) {
        buffer.write('.');
      }
    }

    final formatted = buffer.toString();
    final sign = isNegative ? '-' : '';
    return includePrefix ? '${sign}Rp $formatted' : '$sign$formatted';
  }

  /// Parsing string input user (mis. "Rp 125.000" atau "125.000") ke integer rupiah.
  /// Mengembalikan null jika kosong atau tidak valid.
  static int? parseRupiah(String input) {
    final cleaned = input.replaceAll(RegExp(r'[^0-9]'), '');
    if (cleaned.isEmpty) return null;
    return int.tryParse(cleaned);
  }
}
