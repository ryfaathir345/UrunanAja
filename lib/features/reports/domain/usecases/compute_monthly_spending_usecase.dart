import '../../../expenses/domain/entities/expense_category.dart';
import '../../../expenses/domain/entities/expense_entity.dart';

class MonthlySpendingBucket {
  final int year;
  final int month;
  final String shortLabel;
  final int totalAmount;
  final Map<ExpenseCategory, int> byCategory;

  const MonthlySpendingBucket({
    required this.year,
    required this.month,
    required this.shortLabel,
    required this.totalAmount,
    required this.byCategory,
  });
}

class MonthlySpendingSummary {
  final List<MonthlySpendingBucket> buckets;
  final int maxMonthlyTotal;
  final int sixMonthTotal;

  const MonthlySpendingSummary({
    required this.buckets,
    required this.maxMonthlyTotal,
    required this.sixMonthTotal,
  });

  bool get hasAnySpending => sixMonthTotal > 0;
}

/// Use case domain murni untuk agregasi pengeluaran 6 bulan terakhir (PRD P2-2).
class ComputeMonthlySpendingUseCase {
  static const List<String> _monthAbbr = [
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

  const ComputeMonthlySpendingUseCase();

  MonthlySpendingSummary compute({
    required List<ExpenseEntity> expenses,
    DateTime? referenceDate,
  }) {
    final now = referenceDate ?? DateTime.now();
    final buckets = <MonthlySpendingBucket>[];
    var maxTotal = 0;
    var sixMonthTotal = 0;

    for (var offset = 5; offset >= 0; offset--) {
      final target = DateTime(now.year, now.month - offset, 1);
      final categoryTotals = <ExpenseCategory, int>{
        for (final cat in ExpenseCategory.values) cat: 0,
      };
      var monthTotal = 0;

      for (final expense in expenses) {
        if (expense.createdAt.year == target.year &&
            expense.createdAt.month == target.month) {
          monthTotal += expense.amountTotal;
          categoryTotals[expense.category] =
              (categoryTotals[expense.category] ?? 0) + expense.amountTotal;
        }
      }

      if (monthTotal > maxTotal) {
        maxTotal = monthTotal;
      }
      sixMonthTotal += monthTotal;

      buckets.add(
        MonthlySpendingBucket(
          year: target.year,
          month: target.month,
          shortLabel: _monthAbbr[target.month - 1],
          totalAmount: monthTotal,
          byCategory: Map.unmodifiable(categoryTotals),
        ),
      );
    }

    return MonthlySpendingSummary(
      buckets: buckets,
      maxMonthlyTotal: maxTotal,
      sixMonthTotal: sixMonthTotal,
    );
  }
}
