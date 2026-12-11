enum ExpenseCategory {
  makanan('Makanan'),
  kebersihan('Kebersihan'),
  listrikDanAir('Listrik dan Air'),
  lainnya('Lainnya');

  final String label;
  const ExpenseCategory(this.label);

  static ExpenseCategory fromLabel(String value) {
    return ExpenseCategory.values.firstWhere(
      (c) => c.label == value,
      orElse: () => ExpenseCategory.lainnya,
    );
  }
}
