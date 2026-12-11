import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:urunanaja/core/errors/failures.dart';
import 'package:urunanaja/core/network/network_status_service.dart';
import 'package:urunanaja/core/network/urunan_api_client.dart';
import 'package:urunanaja/core/theme/app_theme.dart';
import 'package:urunanaja/core/utils/telephony_launcher.dart';
import 'package:urunanaja/features/auth/domain/entities/user_entity.dart';
import 'package:urunanaja/features/auth/presentation/providers/auth_provider.dart';
import 'package:urunanaja/features/expenses/domain/entities/debt_entity.dart';
import 'package:urunanaja/features/expenses/domain/entities/expense_category.dart';
import 'package:urunanaja/features/expenses/domain/entities/expense_entity.dart';
import 'package:urunanaja/features/expenses/domain/entities/expense_participant.dart';
import 'package:urunanaja/features/expenses/domain/entities/split_mode.dart';
import 'package:urunanaja/features/expenses/domain/repositories/expense_repository.dart';
import 'package:urunanaja/features/expenses/presentation/providers/expense_provider.dart';
import 'package:urunanaja/features/expenses/presentation/screens/expense_detail_screen.dart';
import 'package:urunanaja/features/household/domain/entities/household_entity.dart';
import 'package:urunanaja/features/household/domain/entities/household_member_entity.dart';
import 'package:urunanaja/features/household/domain/entities/household_role.dart';
import 'package:urunanaja/features/household/presentation/providers/household_provider.dart';

class _FakeTelephonyLauncher implements TelephonyLauncher {
  bool canLaunchResult = true;
  Uri? launchedUri;

  @override
  Future<bool> canLaunch(Uri uri) async => canLaunchResult;

  @override
  Future<bool> launch(Uri uri) async {
    launchedUri = uri;
    return true;
  }
}

class _FakeNudgeApiClient extends UrunanApiClient {
  String? nudgedDebtId;
  bool shouldRateLimit = false;

  _FakeNudgeApiClient()
    : super(
        baseUrl: 'https://api.test',
        httpClient: http.Client(),
        fetchIdToken: ({bool forceRefresh = false}) async => 'jwt',
      );

  @override
  Future<DateTime> sendDebtNudge({
    required String householdId,
    required String debtId,
  }) async {
    if (shouldRateLimit) {
      throw const ServerFailure(
        'Pengingat sudah dikirim hari ini, mohon tunggu sebentar.',
      );
    }
    nudgedDebtId = debtId;
    return DateTime(2026, 12, 11, 10, 0);
  }
}

class _ConfigurableAuthNotifier extends AuthNotifier {
  final UserEntity _user;
  _ConfigurableAuthNotifier(this._user);

  @override
  FutureOr<UserEntity?> build() => _user;
}

class _FakeExpenseRepository implements ExpenseRepository {
  String? markedPaidDebtId;
  String? confirmedDebtId;
  bool failReceiptUrl = false;
  String? receiptUrl = 'https://example.invalid/receipt.jpg';

  @override
  Future<void> markDebtAsPaid({
    required String householdId,
    required String debtId,
    required String actorUid,
  }) async {
    markedPaidDebtId = debtId;
  }

  @override
  Future<void> confirmDebtSettled({
    required String householdId,
    required String debtId,
    required String actorUid,
  }) async {
    confirmedDebtId = debtId;
  }

  @override
  Future<String?> getReceiptDownloadUrl({
    required String householdId,
    required String transactionId,
  }) async {
    if (failReceiptUrl) throw Exception('Storage error');
    return receiptUrl;
  }

  @override
  Future<ExpenseEntity> createExpense(CreateExpenseParams params) =>
      throw UnimplementedError();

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
  final sampleExpense = ExpenseEntity(
    id: 'tx_1',
    householdId: 'kos_1',
    title: 'Token Listrik 100rb',
    amountTotal: 100000,
    category: ExpenseCategory.listrikDanAir,
    storeName: 'Minimarket Melati',
    payerUid: 'u_bima',
    splitMode: SplitMode.equal,
    participants: const [
      ExpenseParticipant(uid: 'u_bima', displayName: 'Bima', share: 50000),
      ExpenseParticipant(uid: 'u_dinda', displayName: 'Dinda', share: 50000),
    ],
    participantUids: const ['u_bima', 'u_dinda'],
    receiptPath: 'households/kos_1/receipts/tx_1.jpg',
    createdBy: 'u_bima',
    createdAt: DateTime(2026, 12, 10, 14, 30),
  );

  DebtEntity buildDebt(DebtStatus status) => DebtEntity(
    id: 'tx_1_u_dinda',
    transactionId: 'tx_1',
    householdId: 'kos_1',
    fromUid: 'u_dinda',
    toUid: 'u_bima',
    amount: 50000,
    status: status,
    createdAt: DateTime(2026, 12, 10, 14, 30),
  );

  Widget buildSubject({
    required UserEntity currentUser,
    required DebtStatus debtStatus,
    required _FakeExpenseRepository repo,
    List<HouseholdMemberEntity>? members,
    TelephonyLauncher? telephonyLauncher,
  }) {
    const args = (householdId: 'kos_1', transactionId: 'tx_1');
    final sampleHousehold = HouseholdEntity(
      id: 'kos_1',
      name: 'Kontrakan Melati',
      inviteCode: 'MLT123',
      createdBy: 'u_bima',
      createdAt: DateTime(2026, 11, 1),
    );
    return ProviderScope(
      overrides: [
        authNotifierProvider.overrideWith(
          () => _ConfigurableAuthNotifier(currentUser),
        ),
        expenseRepositoryProvider.overrideWithValue(repo),
        expenseDetailStreamProvider(args)
            .overrideWith((ref) => Stream.value(sampleExpense)),
        transactionDebtsStreamProvider(args)
            .overrideWith((ref) => Stream.value([buildDebt(debtStatus)])),
        currentHouseholdStreamProvider('kos_1')
            .overrideWith((ref) => Stream.value(sampleHousehold)),
        currentHouseholdMembersStreamProvider('kos_1')
            .overrideWith((ref) => Stream.value(members ?? const [])),
        if (telephonyLauncher != null)
          telephonyLauncherProvider.overrideWithValue(telephonyLauncher),
      ],
      child: MaterialApp(
        theme: AppTheme.lightTheme,
        home: const ExpenseDetailScreen(transactionId: 'tx_1'),
      ),
    );
  }

  const dindaUser = UserEntity(
    id: 'u_dinda',
    email: 'dinda@test.com',
    displayName: 'Dinda',
    householdStatus: HouseholdStatus.hasHousehold,
    householdId: 'kos_1',
  );

  const bimaUser = UserEntity(
    id: 'u_bima',
    email: 'bima@test.com',
    displayName: 'Bima',
    householdStatus: HouseholdStatus.hasHousehold,
    householdId: 'kos_1',
  );

  group('ExpenseDetailScreen Widget Tests (P0-4 & P0-5)', () {
    testWidgets(
      'Menampilkan detail transaksi, pratinjau struk, & dialog zoom struk',
      (tester) async {
        final repo = _FakeExpenseRepository();
        await tester.pumpWidget(
          buildSubject(
            currentUser: dindaUser,
            debtStatus: DebtStatus.belumBayar,
            repo: repo,
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('Token Listrik 100rb'), findsOneWidget);
        expect(find.text('Rp 100.000'), findsOneWidget);
        expect(find.text('Toko: Minimarket Melati'), findsOneWidget);
        expect(find.text('Foto Struk Belanja'), findsOneWidget);
        expect(find.text('Perbesar Foto Struk'), findsOneWidget);

        await tester.ensureVisible(find.text('Perbesar Foto Struk'));
        await tester.tap(find.text('Perbesar Foto Struk'));
        await tester.pumpAndSettle();

        expect(find.text('Struk: Token Listrik 100rb'), findsOneWidget);
        expect(find.byType(InteractiveViewer), findsOneWidget);

        await tester.tap(find.byTooltip('Tutup pratinjau struk'));
        await tester.pumpAndSettle();
        expect(find.byType(InteractiveViewer), findsNothing);
      },
    );

    testWidgets(
      'Error memuat struk menampilkan pesan ramah & tombol Muat Ulang >= 48dp',
      (tester) async {
        final repo = _FakeExpenseRepository()..failReceiptUrl = true;
        await tester.pumpWidget(
          buildSubject(
            currentUser: dindaUser,
            debtStatus: DebtStatus.belumBayar,
            repo: repo,
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('Foto struk belum berhasil dimuat.'), findsOneWidget);
        final retrySize = tester.getSize(
          find.widgetWithText(OutlinedButton, 'Muat Ulang'),
        );
        expect(retrySize.height, greaterThanOrEqualTo(48.0));
      },
    );

    testWidgets(
      'Langkah 1 (Debtor): Dinda menandai Saya Sudah Bayar melalui konfirmasi',
      (tester) async {
        final repo = _FakeExpenseRepository();
        await tester.pumpWidget(
          buildSubject(
            currentUser: dindaUser,
            debtStatus: DebtStatus.belumBayar,
            repo: repo,
          ),
        );
        await tester.pumpAndSettle();

        await tester.ensureVisible(find.text('Saya Sudah Bayar'));
        await tester.tap(find.text('Saya Sudah Bayar'));
        await tester.pumpAndSettle();

        expect(find.text('Tandai Sudah Bayar?'), findsOneWidget);
        await tester.tap(find.text('Ya, Sudah Bayar'));
        await tester.pumpAndSettle();

        expect(repo.markedPaidDebtId, 'tx_1_u_dinda');
      },
    );

    testWidgets(
      'Anti self-confirmation: Debtor tidak melihat tombol Konfirmasi Diterima',
      (tester) async {
        final repo = _FakeExpenseRepository();
        await tester.pumpWidget(
          buildSubject(
            currentUser: dindaUser,
            debtStatus: DebtStatus.menungguKonfirmasi,
            repo: repo,
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('Konfirmasi Diterima'), findsNothing);
        expect(find.text('Saya Sudah Bayar'), findsNothing);
      },
    );

    testWidgets(
      'Langkah 2 (Creditor): Bima mengonfirmasi pelunasan dari Dinda',
      (tester) async {
        final repo = _FakeExpenseRepository();
        await tester.pumpWidget(
          buildSubject(
            currentUser: bimaUser,
            debtStatus: DebtStatus.menungguKonfirmasi,
            repo: repo,
          ),
        );
        await tester.pumpAndSettle();

        await tester.ensureVisible(find.text('Konfirmasi Diterima'));
        await tester.tap(find.text('Konfirmasi Diterima'));
        await tester.pumpAndSettle();

        expect(find.text('Konfirmasi Pelunasan?'), findsOneWidget);
        await tester.tap(
          find.descendant(
            of: find.byType(AlertDialog),
            matching: find.text('Konfirmasi Diterima'),
          ),
        );
        await tester.pumpAndSettle();

        expect(repo.confirmedDebtId, 'tx_1_u_dinda');
      },
    );

    testWidgets(
      'Tagih Sopan membuka bottom sheet dan meluncurkan WhatsApp saat nomor tersedia',
      (tester) async {
        final repo = _FakeExpenseRepository();
        final launcher = _FakeTelephonyLauncher();
        final members = [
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
            phone: '+6281234567890',
          ),
        ];

        await tester.pumpWidget(
          buildSubject(
            currentUser: bimaUser,
            debtStatus: DebtStatus.belumBayar,
            repo: repo,
            members: members,
            telephonyLauncher: launcher,
          ),
        );
        await tester.pumpAndSettle();

        final tagihBtn = find.text('Ingatkan Sopan');
        await tester.ensureVisible(tagihBtn);
        await tester.tap(tagihBtn);
        await tester.pumpAndSettle();

        expect(find.text('Ingatkan Dinda dengan Sopan'), findsOneWidget);
        await tester.tap(find.text('Kirim via WhatsApp'));
        await tester.pumpAndSettle();

        expect(launcher.launchedUri, isNotNull);
        expect(launcher.launchedUri!.scheme, 'https');
        expect(launcher.launchedUri!.host, 'wa.me');
        expect(launcher.launchedUri!.path, '/6281234567890');
        expect(
          launcher.launchedUri!.queryParameters['text'],
          contains('Rp 50.000'),
        );
      },
    );

    testWidgets(
      'Tagih Sopan menampilkan error jika nomor anggota belum tersedia',
      (tester) async {
        final repo = _FakeExpenseRepository();
        final launcher = _FakeTelephonyLauncher();
        final members = [
          HouseholdMemberEntity(
            uid: 'u_dinda',
            displayName: 'Dinda',
            role: HouseholdRole.member,
            joinOrder: 2,
            joinedAt: DateTime(2026, 11, 2),
          ),
        ];

        await tester.pumpWidget(
          buildSubject(
            currentUser: bimaUser,
            debtStatus: DebtStatus.belumBayar,
            repo: repo,
            members: members,
            telephonyLauncher: launcher,
          ),
        );
        await tester.pumpAndSettle();

        final tagihBtn = find.text('Ingatkan Sopan');
        await tester.ensureVisible(tagihBtn);
        await tester.tap(tagihBtn);
        await tester.pumpAndSettle();

        await tester.tap(find.text('Kirim via WhatsApp'));
        await tester.pumpAndSettle();

        expect(launcher.launchedUri, isNull);
        expect(
          find.text('Nomor telepon Dinda belum tersedia di profil.'),
          findsOneWidget,
        );
      },
    );

    testWidgets('Tagih Sopan memberi saran SMS jika WhatsApp tidak terpasang', (
      tester,
    ) async {
      final repo = _FakeExpenseRepository();
      final launcher = _FakeTelephonyLauncher()..canLaunchResult = false;
      final members = [
        HouseholdMemberEntity(
          uid: 'u_dinda',
          displayName: 'Dinda',
          role: HouseholdRole.member,
          joinOrder: 2,
          joinedAt: DateTime(2026, 11, 2),
          phone: '+6281234567890',
        ),
      ];

      await tester.pumpWidget(
        buildSubject(
          currentUser: bimaUser,
          debtStatus: DebtStatus.belumBayar,
          repo: repo,
          members: members,
          telephonyLauncher: launcher,
        ),
      );
      await tester.pumpAndSettle();

      final tagihBtn = find.text('Ingatkan Sopan');
      await tester.ensureVisible(tagihBtn);
      await tester.tap(tagihBtn);
      await tester.pumpAndSettle();

      await tester.tap(find.text('Kirim via WhatsApp'));
      await tester.pumpAndSettle();

      expect(launcher.launchedUri, isNull);
      expect(
        find.text(
          'WhatsApp belum terpasang. Anda dapat menghubungi lewat SMS.',
        ),
        findsOneWidget,
      );
    });

    testWidgets(
      'Menampilkan banner Menunggu sinkron dan chip Menunggu Sinkron saat offline pending write',
      (tester) async {
        const args = (householdId: 'kos_1', transactionId: 'tx_1');
        final repo = _FakeExpenseRepository();
        final pendingExpense = ExpenseEntity(
          id: 'tx_1',
          householdId: 'kos_1',
          title: 'Token Listrik Offline',
          amountTotal: 100000,
          category: ExpenseCategory.listrikDanAir,
          payerUid: 'u_bima',
          splitMode: SplitMode.equal,
          participants: sampleExpense.participants,
          participantUids: sampleExpense.participantUids,
          createdBy: 'u_bima',
          createdAt: DateTime(2026, 12, 11, 10, 0),
          isFromCache: true,
          hasPendingWrites: true,
        );
        final pendingDebt = DebtEntity(
          id: 'tx_1_u_dinda',
          transactionId: 'tx_1',
          householdId: 'kos_1',
          fromUid: 'u_dinda',
          toUid: 'u_bima',
          amount: 50000,
          status: DebtStatus.menungguKonfirmasi,
          createdAt: DateTime(2026, 12, 11, 10, 0),
          isFromCache: true,
          hasPendingWrites: true,
        );

        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              authNotifierProvider.overrideWith(
                () => _ConfigurableAuthNotifier(bimaUser),
              ),
              isOnlineProvider.overrideWith((ref) => Stream.value(false)),
              expenseRepositoryProvider.overrideWithValue(repo),
              expenseDetailStreamProvider(args)
                  .overrideWith((ref) => Stream.value(pendingExpense)),
              transactionDebtsStreamProvider(args)
                  .overrideWith((ref) => Stream.value([pendingDebt])),
              currentHouseholdMembersStreamProvider('kos_1')
                  .overrideWith((ref) => Stream.value(const [])),
            ],
            child: MaterialApp(
              theme: AppTheme.lightTheme,
              home: const ExpenseDetailScreen(transactionId: 'tx_1'),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('Menunggu sinkron'), findsOneWidget);
        expect(find.text('Menunggu Sinkron'), findsWidgets);
      },
    );

    testWidgets(
      'Tombol Kirim Nudge mengirim push sopan dan menampilkan error ramah saat HTTP 429',
      (tester) async {
        const args = (householdId: 'kos_1', transactionId: 'tx_1');
        final repo = _FakeExpenseRepository();
        final fakeApi = _FakeNudgeApiClient();

        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              authNotifierProvider.overrideWith(
                () => _ConfigurableAuthNotifier(bimaUser),
              ),
              urunanApiClientProvider.overrideWithValue(fakeApi),
              expenseRepositoryProvider.overrideWithValue(repo),
              expenseDetailStreamProvider(args)
                  .overrideWith((ref) => Stream.value(sampleExpense)),
              transactionDebtsStreamProvider(args).overrideWith(
                (ref) => Stream.value([buildDebt(DebtStatus.belumBayar)]),
              ),
              currentHouseholdStreamProvider('kos_1').overrideWith(
                (ref) => Stream.value(
                  HouseholdEntity(
                    id: 'kos_1',
                    name: 'Kontrakan Melati',
                    inviteCode: 'MLT123',
                    createdBy: 'u_bima',
                    createdAt: DateTime(2026, 11, 1),
                  ),
                ),
              ),
              currentHouseholdMembersStreamProvider('kos_1')
                  .overrideWith((ref) => Stream.value(const [])),
            ],
            child: MaterialApp(
              theme: AppTheme.lightTheme,
              home: const ExpenseDetailScreen(transactionId: 'tx_1'),
            ),
          ),
        );
        await tester.pumpAndSettle();

        final nudgeBtn = find.text('Kirim Nudge');
        expect(nudgeBtn, findsOneWidget);
        await tester.ensureVisible(nudgeBtn);
        await tester.tap(nudgeBtn);
        await tester.pumpAndSettle();

        expect(fakeApi.nudgedDebtId, 'tx_1_u_dinda');
        expect(
          find.text('Pengingat push sopan telah dikirim ke Dinda.'),
          findsOneWidget,
        );

        // Nudge ke-2 gagal batas 24 jam
        fakeApi.shouldRateLimit = true;
        await tester.tap(nudgeBtn);
        await tester.pumpAndSettle();

        expect(
          find.text('Pengingat sudah dikirim hari ini, mohon tunggu sebentar.'),
          findsOneWidget,
        );
      },
    );

    testWidgets(
      'Anggota biasa yang bukan pembayar tidak melihat tombol Kirim Nudge (DEC-025)',
      (tester) async {
        const rizkyUser = UserEntity(
          id: 'u_rizky',
          email: 'rizky@test.com',
          displayName: 'Rizky',
          householdStatus: HouseholdStatus.hasHousehold,
          householdId: 'kos_1',
        );
        const args = (householdId: 'kos_1', transactionId: 'tx_1');
        final repo = _FakeExpenseRepository();

        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              authNotifierProvider.overrideWith(
                () => _ConfigurableAuthNotifier(rizkyUser),
              ),
              expenseRepositoryProvider.overrideWithValue(repo),
              expenseDetailStreamProvider(args)
                  .overrideWith((ref) => Stream.value(sampleExpense)),
              transactionDebtsStreamProvider(args).overrideWith(
                (ref) => Stream.value([buildDebt(DebtStatus.belumBayar)]),
              ),
              currentHouseholdStreamProvider('kos_1').overrideWith(
                (ref) => Stream.value(
                  HouseholdEntity(
                    id: 'kos_1',
                    name: 'Kontrakan Melati',
                    inviteCode: 'MLT123',
                    createdBy: 'u_bima',
                    createdAt: DateTime(2026, 11, 1),
                  ),
                ),
              ),
              currentHouseholdMembersStreamProvider('kos_1').overrideWith(
                (ref) => Stream.value([
                  HouseholdMemberEntity(
                    uid: 'u_rizky',
                    displayName: 'Rizky',
                    role: HouseholdRole.member,
                    joinOrder: 3,
                    joinedAt: DateTime(2026, 11, 3),
                  ),
                ]),
              ),
            ],
            child: MaterialApp(
              theme: AppTheme.lightTheme,
              home: const ExpenseDetailScreen(transactionId: 'tx_1'),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('Kirim Nudge'), findsNothing);
      },
    );
  });
}
