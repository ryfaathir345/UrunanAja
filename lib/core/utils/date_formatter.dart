/// Utilitas pemformatan tanggal dan waktu bahasa Indonesia (WIB / Asia/Jakarta).
abstract final class DateFormatter {
  static const List<String> _shortMonths = [
    'Jan',
    'Feb',
    'Mar',
    'Apr',
    'Mei',
    'Jun',
    'Jul',
    'Agu',
    'Sep',
    'Okt',
    'Nov',
    'Des',
  ];

  static String formatShortDate(DateTime date) {
    final local = date.toLocal();
    final month = _shortMonths[local.month - 1];
    return '${local.day} $month ${local.year}';
  }

  static String formatDateTime(DateTime date) {
    final local = date.toLocal();
    final hour = local.hour.toString().padLeft(2, '0');
    final minute = local.minute.toString().padLeft(2, '0');
    return '${formatShortDate(local)}, $hour:$minute';
  }
}
