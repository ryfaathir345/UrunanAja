import 'dart:async';
import 'dart:typed_data';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/errors/failures.dart';
import '../../../../core/services/firebase/firebase_providers.dart';
import '../../../../core/utils/telephony_launcher.dart';
import '../../data/datasources/expense_draft_local_data_source.dart';
import '../../data/datasources/expense_remote_data_source.dart';
import '../../data/datasources/location_store_suggestion_service.dart';
import '../../data/repositories/expense_repository_impl.dart';
import '../../domain/entities/debt_entity.dart';
import '../../domain/entities/expense_category.dart';
import '../../domain/entities/expense_entity.dart';
import '../../domain/entities/expense_participant.dart';
import '../../domain/entities/split_mode.dart';
import '../../domain/repositories/expense_repository.dart';
import '../../domain/usecases/build_telephony_reminder_usecase.dart';
import '../../domain/usecases/calculate_split_usecase.dart';
import '../../domain/usecases/create_expense_usecase.dart';
import '../../domain/usecases/settle_debt_usecase.dart';

/// Ringkasan saldo utang-piutang pribadi yang dihitung reaktif dari stream `debts`.
/// Sesuai PRD P0-5 & P0-6: saldo hanya berubah setelah status mencapai `lunas`.
class UserBalanceSummary {
  final int totalOwed;
  final int totalReceivable;
  final int activeUnpaidCount;
  final int awaitingConfirmationCount;

  const UserBalanceSummary({
    required this.totalOwed,
    required this.totalReceivable,
    required this.activeUnpaidCount,
    required this.awaitingConfirmationCount,
  });

  static const empty = UserBalanceSummary(
    totalOwed: 0,
    totalReceivable: 0,
    activeUnpaidCount: 0,
    awaitingConfirmationCount: 0,
  );

  static UserBalanceSummary fromDebts({
    required List<DebtEntity> debts,
    required String userUid,
  }) {
    var owed = 0;
    var receivable = 0;
    var unpaidCount = 0;
    var awaitingCount = 0;

    for (final debt in debts) {
      if (debt.isSettled) continue;
      if (debt.fromUid == userUid) {
        owed += debt.amount;
        if (debt.isUnpaid) {
          unpaidCount++;
        } else if (debt.isAwaitingConfirmation) {
          awaitingCount++;
        }
      } else if (debt.toUid == userUid) {
        receivable += debt.amount;
        if (debt.isAwaitingConfirmation) {
          awaitingCount++;
        }
      }
    }

    return UserBalanceSummary(
      totalOwed: owed,
      totalReceivable: receivable,
      activeUnpaidCount: unpaidCount,
      awaitingConfirmationCount: awaitingCount,
    );
  }
}

final expenseRemoteDataSourceProvider = Provider<ExpenseRemoteDataSource>((
  ref,
) {
  return ExpenseRemoteDataSourceImpl(
    firestoreService: ref.watch(firestoreServiceProvider),
    storageService: ref.watch(storageServiceProvider),
  );
});

final expenseRepositoryProvider = Provider<ExpenseRepository>((ref) {
  return ExpenseRepositoryImpl(
    remoteDataSource: ref.watch(expenseRemoteDataSourceProvider),
  );
});

final calculateSplitUseCaseProvider = Provider<CalculateSplitUseCase>((ref) {
  return const CalculateSplitUseCase();
});

final createExpenseUseCaseProvider = Provider<CreateExpenseUseCase>((ref) {
  return CreateExpenseUseCase(
    repository: ref.watch(expenseRepositoryProvider),
    calculateSplit: ref.watch(calculateSplitUseCaseProvider),
  );
});

final settleDebtUseCaseProvider = Provider<SettleDebtUseCase>((ref) {
  return SettleDebtUseCase(repository: ref.watch(expenseRepositoryProvider));
});

final buildTelephonyReminderUseCaseProvider =
    Provider<BuildTelephonyReminderUseCase>((ref) {
      return const BuildTelephonyReminderUseCase();
    });

final telephonyLauncherProvider = Provider<TelephonyLauncher>((ref) {
  return const UrlLauncherTelephonyLauncher();
});

final expenseDraftStorageProvider = Provider<ExpenseDraftStorage>((ref) {
  return SharedPreferencesExpenseDraftStorage();
});

/// Stream daftar pengeluaran rumah (terbaru di atas).
final householdExpensesStreamProvider =
    StreamProvider.family<List<ExpenseEntity>, String>((ref, householdId) {
      return ref.watch(expenseRepositoryProvider).watchExpenses(householdId);
    });

/// Stream detail satu transaksi.
final expenseDetailStreamProvider =
    StreamProvider.family<
      ExpenseEntity?,
      ({String householdId, String transactionId})
    >((ref, args) {
      return ref
          .watch(expenseRepositoryProvider)
          .watchExpenseById(
            householdId: args.householdId,
            transactionId: args.transactionId,
          );
    });

/// Stream seluruh utang-piutang dalam rumah.
final householdDebtsStreamProvider =
    StreamProvider.family<List<DebtEntity>, String>((ref, householdId) {
      return ref
          .watch(expenseRepositoryProvider)
          .watchHouseholdDebts(householdId);
    });

/// Stream utang untuk satu transaksi.
final transactionDebtsStreamProvider =
    StreamProvider.family<
      List<DebtEntity>,
      ({String householdId, String transactionId})
    >((ref, args) {
      return ref
          .watch(expenseRepositoryProvider)
          .watchDebtsForTransaction(
            householdId: args.householdId,
            transactionId: args.transactionId,
          );
    });

/// Mengambil URL unduhan foto struk dari Firebase Storage untuk ditampilkan di detail transaksi.
final receiptDownloadUrlProvider =
    FutureProvider.family<
      String?,
      ({String householdId, String transactionId})
    >((ref, args) {
      return ref
          .watch(expenseRepositoryProvider)
          .getReceiptDownloadUrl(
            householdId: args.householdId,
            transactionId: args.transactionId,
          );
    });

class ExpenseActionNotifier extends AsyncNotifier<void> {
  @override
  FutureOr<void> build() => null;

  Future<ExpenseEntity> createExpense({
    required String householdId,
    required String title,
    required int amountTotal,
    required ExpenseCategory category,
    String? storeName,
    required String payerUid,
    required String createdBy,
    required SplitMode splitMode,
    required List<ExpenseParticipant> participants,
    Uint8List? compressedReceiptBytes,
  }) async {
    state = const AsyncLoading();
    try {
      final useCase = ref.read(createExpenseUseCaseProvider);
      final expense = await useCase(
        householdId: householdId,
        title: title,
        amountTotal: amountTotal,
        category: category,
        storeName: storeName,
        payerUid: payerUid,
        createdBy: createdBy,
        splitMode: splitMode,
        participants: participants,
        compressedReceiptBytes: compressedReceiptBytes,
      );
      state = const AsyncData(null);
      return expense;
    } catch (e, stack) {
      final failure = e is Failure
          ? e
          : ServerFailure('Gagal menyimpan pengeluaran: $e');
      state = AsyncError(failure, stack);
      rethrow;
    }
  }

  Future<void> markDebtAsPaid({
    required DebtEntity debt,
    required String actorUid,
  }) async {
    state = const AsyncLoading();
    try {
      await ref
          .read(settleDebtUseCaseProvider)
          .markAsPaid(debt: debt, actorUid: actorUid);
      state = const AsyncData(null);
    } catch (e, stack) {
      final failure = e is Failure
          ? e
          : ServerFailure('Gagal menandai pembayaran: $e');
      state = AsyncError(failure, stack);
      rethrow;
    }
  }

  Future<void> confirmDebtSettled({
    required DebtEntity debt,
    required String actorUid,
  }) async {
    state = const AsyncLoading();
    try {
      await ref
          .read(settleDebtUseCaseProvider)
          .confirmSettled(debt: debt, actorUid: actorUid);
      state = const AsyncData(null);
    } catch (e, stack) {
      final failure = e is Failure
          ? e
          : ServerFailure('Gagal mengonfirmasi pelunasan: $e');
      state = AsyncError(failure, stack);
      rethrow;
    }
  }
}

final expenseActionNotifierProvider =
    AsyncNotifierProvider<ExpenseActionNotifier, void>(
      ExpenseActionNotifier.new,
    );

final locationStoreSuggestionServiceProvider =
    Provider<LocationStoreSuggestionService>((ref) {
      return const GeolocatorStoreSuggestionService();
    });
