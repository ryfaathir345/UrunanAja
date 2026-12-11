import '../../../../core/errors/exceptions.dart';
import '../../../../core/errors/failures.dart';
import '../../domain/entities/debt_entity.dart';
import '../../domain/entities/expense_entity.dart';
import '../../domain/repositories/expense_repository.dart';
import '../datasources/expense_remote_data_source.dart';

class ExpenseRepositoryImpl implements ExpenseRepository {
  final ExpenseRemoteDataSource remoteDataSource;

  ExpenseRepositoryImpl({required this.remoteDataSource});

  @override
  Future<ExpenseEntity> createExpense(CreateExpenseParams params) async {
    try {
      return await remoteDataSource.createExpense(params);
    } on ServerException catch (e) {
      throw ServerFailure(e.message);
    } on Failure {
      rethrow;
    } catch (e) {
      throw ServerFailure('Gagal menyimpan transaksi: $e');
    }
  }

  @override
  Stream<List<ExpenseEntity>> watchExpenses(String householdId) {
    return remoteDataSource.watchExpenses(householdId);
  }

  @override
  Stream<ExpenseEntity?> watchExpenseById({
    required String householdId,
    required String transactionId,
  }) {
    return remoteDataSource.watchExpenseById(
      householdId: householdId,
      transactionId: transactionId,
    );
  }

  @override
  Stream<List<DebtEntity>> watchHouseholdDebts(String householdId) {
    return remoteDataSource.watchHouseholdDebts(householdId);
  }

  @override
  Stream<List<DebtEntity>> watchDebtsForTransaction({
    required String householdId,
    required String transactionId,
  }) {
    return remoteDataSource.watchDebtsForTransaction(
      householdId: householdId,
      transactionId: transactionId,
    );
  }

  @override
  Future<void> markDebtAsPaid({
    required String householdId,
    required String debtId,
    required String actorUid,
  }) async {
    try {
      await remoteDataSource.markDebtAsPaid(
        householdId: householdId,
        debtId: debtId,
      );
    } on ServerException catch (e) {
      throw ServerFailure(e.message);
    } catch (e) {
      throw ServerFailure('Gagal menandai pembayaran: $e');
    }
  }

  @override
  Future<void> confirmDebtSettled({
    required String householdId,
    required String debtId,
    required String actorUid,
  }) async {
    try {
      await remoteDataSource.confirmDebtSettled(
        householdId: householdId,
        debtId: debtId,
      );
    } on ServerException catch (e) {
      throw ServerFailure(e.message);
    } catch (e) {
      throw ServerFailure('Gagal mengonfirmasi pelunasan: $e');
    }
  }

  @override
  Future<String?> getReceiptDownloadUrl({
    required String householdId,
    required String transactionId,
  }) {
    return remoteDataSource.getReceiptDownloadUrl(
      householdId: householdId,
      transactionId: transactionId,
    );
  }
}
