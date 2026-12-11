abstract final class RouteConstants {
  static const String splash = '/';
  static const String login = '/login';
  static const String verifyEmail = '/verifikasi-email';
  static const String householdSetup = '/rumah/setup';
  static const String home = '/beranda';
  static const String chores = '/piket';
  static const String reports = '/laporan';
  static const String profile = '/profil';
  static const String newExpense = '/transaksi/baru';
  static const String expenseDetail = '/transaksi/:id';

  static String expenseDetailPath(String transactionId) =>
      '/transaksi/$transactionId';
}
