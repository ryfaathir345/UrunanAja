import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:urunanaja/app/router/route_constants.dart';
import 'package:urunanaja/core/errors/failures.dart';
import 'package:urunanaja/core/theme/app_theme.dart';
import 'package:urunanaja/features/auth/domain/entities/user_entity.dart';
import 'package:urunanaja/features/auth/presentation/providers/auth_provider.dart';
import 'package:urunanaja/features/expenses/data/datasources/expense_draft_local_data_source.dart';
import 'package:urunanaja/features/expenses/data/datasources/location_store_suggestion_service.dart';
import 'package:urunanaja/features/expenses/domain/entities/debt_entity.dart';
import 'package:urunanaja/features/expenses/domain/entities/expense_entity.dart';
import 'package:urunanaja/features/expenses/domain/repositories/expense_repository.dart';
import 'package:urunanaja/features/expenses/domain/usecases/suggest_store_name_usecase.dart';
import 'package:urunanaja/features/expenses/presentation/providers/expense_provider.dart';
import 'package:urunanaja/features/expenses/presentation/screens/new_expense_screen.dart';
import 'package:urunanaja/features/household/domain/entities/household_member_entity.dart';
import 'package:urunanaja/features/household/domain/entities/household_role.dart';
import 'package:urunanaja/features/household/presentation/providers/household_provider.dart';

class _FakeAuthNotifier extends AuthNotifier {
  @override
  FutureOr<UserEntity?> build() {
    return const UserEntity(
      id: 'u_bima',
      email: 'bima@test.com',
      displayName: 'Bima',
      householdStatus: HouseholdStatus.hasHousehold,
      householdId: 'kos_1',
    );
  }
}

class _FakeLocationStoreSuggestionService
    implements LocationStoreSuggestionService {
  bool shouldDenyPermission = false;

  @override
  Future<StoreLocationSuggestion> suggestStoreFromCurrentLocation() async {
    if (shouldDenyPermission) {
      throw const ValidationFailure(
        'Izin lokasi ditolak. Isi nama toko secara manual atau izinkan akses lokasi.',
      );
    }
    return const StoreLocationSuggestion(
      primarySuggestion: 'Indomaret Melati, Jl. Melati No. 12',
      alternatives: ['Indomaret Melati', 'Jl. Melati No. 12'],
      areaLabel: 'Coblong, Bandung',
    );
  }
}

class _InMemoryDraftStorage implements ExpenseDraftStorage {
  ExpenseDraftData? storedDraft;
  bool clearCalled = false;

  _InMemoryDraftStorage([this.storedDraft]);

  @override
  Future<void> clearDraft(String householdId) async {
    storedDraft = null;
    clearCalled = true;
  }

  @override
  Future<ExpenseDraftData?> loadDraft(String householdId) async => storedDraft;

  @override
  Future<void> saveDraft(String householdId, ExpenseDraftData draft) async {
    storedDraft = draft.hasMeaningfulContent ? draft : null;
  }
}

class _FakeExpenseRepository implements ExpenseRepository {
  CreateExpenseParams? capturedParams;
  bool shouldFailNetwork = false;

  @override
  Future<ExpenseEntity> createExpense(CreateExpenseParams params) async {
    if (shouldFailNetwork) {
      throw const ServerFailure('Koneksi ke server gagal. Coba lagi.');
    }
    capturedParams = params;
    return ExpenseEntity(
      id: 'tx_created_1',
      householdId: params.householdId,
      title: params.title,
      amountTotal: params.amountTotal,
      category: params.category,
      storeName: params.storeName,
      payerUid: params.payerUid,
      splitMode: params.splitMode,
      participants: params.participants,
      participantUids: params.participants.map((p) => p.uid).toList(),
      createdBy: params.createdBy,
      createdAt: DateTime(2026, 12, 10),
    );
  }

  @override
  Future<void> confirmDebtSettled({
    required String householdId,
    required String debtId,
    required String actorUid,
  }) async {}

  @override
  Future<String?> getReceiptDownloadUrl({
    required String householdId,
    required String transactionId,
  }) async => null;

  @override
  Future<void> markDebtAsPaid({
    required String householdId,
    required String debtId,
    required String actorUid,
  }) async {}

  @override
  Stream<List<DebtEntity>> watchDebtsForTransaction({
    required String householdId,
    required String transactionId,
  }) => const Stream.empty();

  @override
  Stream<ExpenseEntity?> watchExpenseById({
    required String householdId,
    required String transactionId,
  }) => const Stream.empty();

  @override
  Stream<List<ExpenseEntity>> watchExpenses(String householdId) =>
      const Stream.empty();

  @override
  Stream<List<DebtEntity>> watchHouseholdDebts(String householdId) =>
      const Stream.empty();
}

void main() {
  final sampleMembers = [
    HouseholdMemberEntity(
      uid: 'u_bima',
      displayName: 'Bima',
      role: HouseholdRole.coordinator,
      joinOrder: 1,
      joinedAt: DateTime(2026, 11, 1),
    ),
    HouseholdMemberEntity(
      uid: 'u_dinda',
      displayName: 'Dinda',
      role: HouseholdRole.member,
      joinOrder: 2,
      joinedAt: DateTime(2026, 11, 2),
    ),
    HouseholdMemberEntity(
      uid: 'u_rizky',
      displayName: 'Rizky',
      role: HouseholdRole.member,
      joinOrder: 3,
      joinedAt: DateTime(2026, 11, 3),
    ),
  ];

  Widget buildSubject(
    _FakeExpenseRepository repo, {
    _InMemoryDraftStorage? draftStorage,
    LocationStoreSuggestionService? locationService,
  }) {
    final storage = draftStorage ?? _InMemoryDraftStorage();
    final lbsService = locationService ?? _FakeLocationStoreSuggestionService();
    final router = GoRouter(
      initialLocation: RouteConstants.newExpense,
      routes: [
        GoRoute(
          path: RouteConstants.newExpense,
          builder: (_, _) => const NewExpenseScreen(),
        ),
        GoRoute(
          path: RouteConstants.expenseDetail,
          builder: (_, state) =>
              Scaffold(body: Text('DETAIL:${state.pathParameters['id']}')),
        ),
      ],
    );

    return ProviderScope(
      overrides: [
        authNotifierProvider.overrideWith(_FakeAuthNotifier.new),
        expenseRepositoryProvider.overrideWithValue(repo),
        expenseDraftStorageProvider.overrideWithValue(storage),
        locationStoreSuggestionServiceProvider.overrideWithValue(lbsService),
        currentHouseholdMembersStreamProvider('kos_1')
            .overrideWith((ref) => Stream.value(sampleMembers)),
      ],
      child: MaterialApp.router(
        theme: AppTheme.lightTheme,
        routerConfig: router,
      ),
    );
  }

  group('NewExpenseScreen Widget Tests', () {
    testWidgets('Negatif: Nominal 0 atau kosong ditolak dengan pesan sopan', (
      tester,
    ) async {
      final repo = _FakeExpenseRepository();
      await tester.pumpWidget(buildSubject(repo));
      await tester.pumpAndSettle();

      await tester.ensureVisible(find.text('Simpan Transaksi'));
      await tester.tap(find.text('Simpan Transaksi'));
      await tester.pumpAndSettle();

      expect(find.text('Nominal harus lebih dari Rp 0'), findsOneWidget);
      expect(repo.capturedParams, isNull);
    });

    testWidgets(
      'Positif: Bagi Rata 3 orang Rp 100.000 tampil pratinjau & simpan berhasil',
      (tester) async {
        final repo = _FakeExpenseRepository();
        await tester.pumpWidget(buildSubject(repo));
        await tester.pumpAndSettle();

        final textFields = find.byType(TextField);
        await tester.enterText(textFields.at(0), '100000');
        await tester.enterText(textFields.at(1), 'Token Listrik');
        await tester.pumpAndSettle();

        expect(find.text('Pratinjau Pembagian'), findsOneWidget);
        expect(find.text('Rp 33.334'), findsOneWidget);
        expect(find.text('Rp 33.333'), findsNWidgets(2));

        await tester.ensureVisible(find.text('Simpan Transaksi'));
        await tester.tap(find.text('Simpan Transaksi'));
        await tester.pumpAndSettle();

        expect(repo.capturedParams, isNotNull);
        expect(repo.capturedParams!.amountTotal, 100000);
        expect(repo.capturedParams!.title, 'Token Listrik');
        expect(find.text('DETAIL:tx_created_1'), findsOneWidget);
      },
    );

    testWidgets(
      'Positif (DEC-020): Mode Pilih Anggota dengan pembayar share Rp 0',
      (tester) async {
        final repo = _FakeExpenseRepository();
        await tester.pumpWidget(buildSubject(repo));
        await tester.pumpAndSettle();

        final mainFields = find.byType(TextField);
        await tester.enterText(mainFields.at(0), '150000');
        await tester.enterText(mainFields.at(1), 'Titip Galon & Gas');
        await tester.pumpAndSettle();

        await tester.ensureVisible(find.text('Pilih Anggota'));
        await tester.tap(find.text('Pilih Anggota'));
        await tester.pumpAndSettle();

        // Field index: 0=Nominal, 1=Keperluan, 2=Toko, 3=Bima(0), 4=Dinda, 5=Rizky
        final allFields = find.byType(TextField);
        await tester.enterText(allFields.at(4), '75000');
        await tester.enterText(allFields.at(5), '75000');
        await tester.pumpAndSettle();

        await tester.ensureVisible(find.text('Simpan Transaksi'));
        await tester.tap(find.text('Simpan Transaksi'));
        await tester.pumpAndSettle();

        expect(repo.capturedParams, isNotNull);
        final bimaShare = repo.capturedParams!.participants
            .firstWhere((p) => p.uid == 'u_bima')
            .share;
        expect(bimaShare, 0);
        expect(find.text('DETAIL:tx_created_1'), findsOneWidget);
      },
    );

    testWidgets('Kegagalan jaringan menampilkan error ramah tanpa crash', (
      tester,
    ) async {
      final repo = _FakeExpenseRepository()..shouldFailNetwork = true;
      await tester.pumpWidget(buildSubject(repo));
      await tester.pumpAndSettle();

      final textFields = find.byType(TextField);
      await tester.enterText(textFields.at(0), '60000');
      await tester.enterText(textFields.at(1), 'Sabun Cuci');
      await tester.pumpAndSettle();

      await tester.ensureVisible(find.text('Simpan Transaksi'));
      await tester.tap(find.text('Simpan Transaksi'));
      await tester.pumpAndSettle();

      expect(find.text('Koneksi ke server gagal. Coba lagi.'), findsOneWidget);
    });

    testWidgets(
      'Draf pengeluaran dipulihkan otomatis, dapat dihapus, dan dibersihkan saat tersimpan',
      (tester) async {
        final repo = _FakeExpenseRepository();
        final storage = _InMemoryDraftStorage(
          const ExpenseDraftData(
            amountText: '75000',
            title: 'Beras & Telur',
            storeName: 'Warung Bu Sari',
            categoryLabel: 'Makanan',
            splitModeValue: 'equal',
            selectedEqualUids: ['u_bima', 'u_dinda'],
          ),
        );

        await tester.pumpWidget(buildSubject(repo, draftStorage: storage));
        await tester.pumpAndSettle();

        expect(
          find.text('Draf pengeluaran sebelumnya dipulihkan.'),
          findsOneWidget,
        );
        expect(find.text('75000'), findsOneWidget);
        expect(find.text('Beras & Telur'), findsOneWidget);

        await tester.tap(find.text('Hapus'));
        await tester.pumpAndSettle();
        expect(storage.clearCalled, isTrue);
        expect(
          find.text('Draf pengeluaran sebelumnya dipulihkan.'),
          findsNothing,
        );

        final textFields = find.byType(TextField);
        await tester.enterText(textFields.at(0), '60000');
        await tester.enterText(textFields.at(1), 'Galon Baru');
        await tester.pump(const Duration(milliseconds: 300));
        expect(storage.storedDraft?.title, 'Galon Baru');

        await tester.ensureVisible(find.text('Simpan Transaksi'));
        await tester.tap(find.text('Simpan Transaksi'));
        await tester.pumpAndSettle();

        expect(find.text('DETAIL:tx_created_1'), findsOneWidget);
        expect(storage.storedDraft, isNull);
      },
    );

    testWidgets(
      'LBS Isi dari Lokasi mengisi nama toko dan tetap dapat diedit/disimpan jika izin ditolak',
      (tester) async {
        final repo = _FakeExpenseRepository();
        final lbsService = _FakeLocationStoreSuggestionService();

        await tester.pumpWidget(
          buildSubject(repo, locationService: lbsService),
        );
        await tester.pumpAndSettle();

        final locationBtn = find.widgetWithText(
          OutlinedButton,
          'Isi dari Lokasi',
        );
        expect(locationBtn, findsOneWidget);
        expect(tester.getSize(locationBtn).height, greaterThanOrEqualTo(48.0));

        await tester.tap(locationBtn);
        await tester.pumpAndSettle();

        expect(find.text('Indomaret Melati, Jl. Melati No. 12'), findsWidgets);
        expect(
          find.text(
            'Saran lokasi: Coblong, Bandung. Tetap bisa diedit manual.',
          ),
          findsOneWidget,
        );

        lbsService.shouldDenyPermission = true;
        await tester.tap(locationBtn);
        await tester.pumpAndSettle();

        expect(find.textContaining('Izin lokasi ditolak'), findsOneWidget);

        final textFields = find.byType(TextField);
        await tester.enterText(textFields.at(0), '40000');
        await tester.enterText(textFields.at(1), 'Galon & Gas');
        await tester.enterText(textFields.at(2), 'Warung Pak Budi');
        await tester.pumpAndSettle();

        await tester.ensureVisible(find.text('Simpan Transaksi'));
        await tester.tap(find.text('Simpan Transaksi'));
        await tester.pumpAndSettle();

        expect(repo.capturedParams?.storeName, 'Warung Pak Budi');
        expect(find.text('DETAIL:tx_created_1'), findsOneWidget);
      },
    );
  });
}
