import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/errors/failures.dart';
import '../../../../core/network/network_status_service.dart';
import '../../../../core/network/urunan_api_client.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_radius.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/utils/currency_formatter.dart';
import '../../../../core/utils/date_formatter.dart';
import '../../../../shared/widgets/app_card.dart';
import '../../../../shared/widgets/app_confirmation_dialog.dart';
import '../../../../shared/widgets/app_empty_state.dart';
import '../../../../shared/widgets/app_error_state.dart';
import '../../../../shared/widgets/app_loading_indicator.dart';
import '../../../../shared/widgets/app_status_chip.dart';
import '../../../../shared/widgets/section_header.dart';
import '../../../../shared/widgets/sync_status_banner.dart';
import '../../../auth/presentation/providers/auth_provider.dart';
import '../../../household/domain/entities/household_member_entity.dart';
import '../../../household/presentation/providers/household_provider.dart';
import '../../domain/entities/debt_entity.dart';
import '../../domain/entities/expense_entity.dart';
import '../../domain/usecases/build_telephony_reminder_usecase.dart';
import '../providers/expense_provider.dart';

class ExpenseDetailScreen extends ConsumerWidget {
  final String transactionId;

  const ExpenseDetailScreen({super.key, required this.transactionId});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final user = ref.watch(authNotifierProvider).asData?.value;
    final hid = user?.householdId;

    if (hid == null || user == null) {
      return Scaffold(
        appBar: AppBar(title: const Text('Detail Transaksi')),
        body: const AppErrorState(
          message: 'Data rumah tidak ditemukan. Silakan masuk kembali.',
        ),
      );
    }

    final args = (householdId: hid, transactionId: transactionId);
    final expenseAsync = ref.watch(expenseDetailStreamProvider(args));
    final debtsAsync = ref.watch(transactionDebtsStreamProvider(args));
    final householdAsync = ref.watch(currentHouseholdStreamProvider(hid));
    final membersAsync = ref.watch(currentHouseholdMembersStreamProvider(hid));
    final actionState = ref.watch(expenseActionNotifierProvider);

    final household = householdAsync.asData?.value;
    final householdName = household?.name ?? 'Rumah';
    final members =
        membersAsync.asData?.value ?? const <HouseholdMemberEntity>[];
    final currentMember = members.where((m) => m.uid == user.id).firstOrNull;
    final isCoordinator =
        (currentMember?.isCoordinator ?? false) ||
        household?.createdBy == user.id;
    final isOffline = ref.watch(isOnlineProvider).asData?.value == false;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Detail Transaksi'),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          tooltip: 'Kembali',
          onPressed: () => context.pop(),
        ),
      ),
      body: expenseAsync.when(
        loading: () => const Center(child: AppLoadingIndicator()),
        error: (err, _) => AppErrorState(
          message: 'Gagal memuat detail transaksi.',
          onRetry: () => ref.invalidate(expenseDetailStreamProvider(args)),
        ),
        data: (expense) {
          if (expense == null) {
            return const AppEmptyState(
              icon: Icons.receipt_long_outlined,
              title: 'Transaksi tidak ditemukan',
              description: 'Data pengeluaran yang dicari belum tersedia atau telah dihapus.',
            );
          }

          final debts = debtsAsync.asData?.value ?? const <DebtEntity>[];
          final aggregateStatus = _computeAggregateStatus(debts);
          final hasPendingWrites =
              expense.hasPendingWrites || debts.any((d) => d.hasPendingWrites);
          final isFromCache =
              expense.isFromCache || debts.any((d) => d.isFromCache);

          return SingleChildScrollView(
            padding: const EdgeInsets.all(AppSpacing.pageMargin),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                SyncStatusBanner(
                  isOffline: isOffline,
                  isFromCache: isFromCache,
                  hasPendingWrites: hasPendingWrites,
                ),
                _ExpenseHeaderCard(
                  expense: expense,
                  aggregateStatus: aggregateStatus,
                ),
                if (expense.receiptPath != null) ...[
                  const SizedBox(height: AppSpacing.xl),
                  const AppSectionHeader(title: 'Foto Struk Belanja'),
                  const SizedBox(height: AppSpacing.sm),
                  _ReceiptPreviewCard(args: args, expenseTitle: expense.title),
                ],
                const SizedBox(height: AppSpacing.xl),
                const AppSectionHeader(
                  title: 'Rincian Pembagian & Status',
                  subtitle: 'Saldo baru berubah setelah penerima mengonfirmasi pelunasan.',
                ),
                const SizedBox(height: AppSpacing.sm),
                ...expense.participants.map((participant) {
                  final isPayer = participant.uid == expense.payerUid;
                  final debt = debts
                      .where((d) => d.fromUid == participant.uid)
                      .firstOrNull;

                  return Padding(
                    padding: const EdgeInsets.only(bottom: AppSpacing.sm),
                    child: _ParticipantSettlementTile(
                      displayName: participant.displayName,
                      share: participant.share,
                      isPayer: isPayer,
                      debt: debt,
                      currentUserUid: user.id,
                      isBusy: actionState.isLoading,
                      onMarkPaid: debt == null
                          ? null
                          : () => _handleMarkPaid(
                              context: context,
                              ref: ref,
                              debt: debt,
                              actorUid: user.id,
                            ),
                      onConfirmSettled: debt == null
                          ? null
                          : () => _handleConfirmSettled(
                              context: context,
                              ref: ref,
                              debt: debt,
                              actorUid: user.id,
                              debtorName: participant.displayName,
                            ),
                      onRemind:
                          (debt == null ||
                              debt.isSettled ||
                              debt.fromUid == user.id)
                          ? null
                          : () => _handleRemindDebtor(
                              context: context,
                              ref: ref,
                              debt: debt,
                              debtorName: participant.displayName,
                              debtorPhone: members
                                  .where((m) => m.uid == debt.fromUid)
                                  .firstOrNull
                                  ?.phone,
                              expenseTitle: expense.title,
                              householdName: householdName,
                            ),
                      onNudge:
                          (debt == null ||
                              debt.isSettled ||
                              debt.fromUid == user.id ||
                              (!isCoordinator && debt.toUid != user.id))
                          ? null
                          : () => _handleNudgeDebtor(
                              context: context,
                              ref: ref,
                              householdId: hid,
                              debtId: debt.id,
                              debtorName: participant.displayName,
                            ),
                    ),
                  );
                }),
                const SizedBox(height: AppSpacing.xl),
              ],
            ),
          );
        },
      ),
    );
  }

  AppStatusType _computeAggregateStatus(List<DebtEntity> debts) {
    if (debts.isEmpty) return AppStatusType.lunas;
    if (debts.every((d) => d.isSettled)) return AppStatusType.lunas;
    if (debts.any((d) => d.isUnpaid)) return AppStatusType.belumBayar;
    return AppStatusType.menunggu;
  }

  Future<void> _handleMarkPaid({
    required BuildContext context,
    required WidgetRef ref,
    required DebtEntity debt,
    required String actorUid,
  }) async {
    final confirmed = await AppConfirmationDialog.show(
      context: context,
      title: 'Tandai Sudah Bayar?',
      message:
          'Pastikan Anda sudah mentransfer ${CurrencyFormatter.formatRupiah(debt.amount)}. Status akan berubah menjadi Menunggu konfirmasi sampai penerima mengonfirmasi.',
      confirmLabel: 'Ya, Sudah Bayar',
    );
    if (confirmed != true || !context.mounted) return;

    try {
      await ref
          .read(expenseActionNotifierProvider.notifier)
          .markDebtAsPaid(debt: debt, actorUid: actorUid);
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Pembayaran ditandai. Menunggu konfirmasi dari penerima.',
          ),
        ),
      );
    } catch (e) {
      if (!context.mounted) return;
      final message = e is Failure ? e.message : e.toString();
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(message), backgroundColor: AppColors.error),
      );
    }
  }

  Future<void> _handleConfirmSettled({
    required BuildContext context,
    required WidgetRef ref,
    required DebtEntity debt,
    required String actorUid,
    required String debtorName,
  }) async {
    final confirmed = await AppConfirmationDialog.show(
      context: context,
      title: 'Konfirmasi Pelunasan?',
      message:
          'Konfirmasi bahwa Anda telah menerima ${CurrencyFormatter.formatRupiah(debt.amount)} dari $debtorName. Status Lunas bersifat permanen dan saldo akan diperbarui.',
      confirmLabel: 'Konfirmasi Diterima',
    );
    if (confirmed != true || !context.mounted) return;

    try {
      await ref
          .read(expenseActionNotifierProvider.notifier)
          .confirmDebtSettled(debt: debt, actorUid: actorUid);
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Pelunasan dikonfirmasi. Saldo telah diperbarui.'),
        ),
      );
    } catch (e) {
      if (!context.mounted) return;
      final message = e is Failure ? e.message : e.toString();
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(message), backgroundColor: AppColors.error),
      );
    }
  }

  Future<void> _handleRemindDebtor({
    required BuildContext context,
    required WidgetRef ref,
    required DebtEntity debt,
    required String debtorName,
    required String? debtorPhone,
    required String expenseTitle,
    required String householdName,
  }) async {
    final channel = await showModalBottomSheet<ReminderChannel>(
      context: context,
      backgroundColor: AppColors.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (context) => _TelephonyChannelSheet(debtorName: debtorName),
    );
    if (channel == null || !context.mounted) return;

    final builder = ref.read(buildTelephonyReminderUseCaseProvider);
    final launcher = ref.read(telephonyLauncherProvider);

    try {
      final uri = builder.buildUri(
        channel: channel,
        rawPhone: debtorPhone,
        debtorName: debtorName,
        expenseTitle: expenseTitle,
        amount: debt.amount,
        householdName: householdName,
      );

      final canLaunch = await launcher.canLaunch(uri);
      if (!canLaunch) {
        if (!context.mounted) return;
        final fallbackMsg = channel == ReminderChannel.whatsapp
            ? 'WhatsApp belum terpasang. Anda dapat menghubungi lewat SMS.'
            : 'Aplikasi ${channel.label} tidak tersedia di perangkat ini.';
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(fallbackMsg)));
        return;
      }

      await launcher.launch(uri);
    } on ValidationFailure catch (e) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(e.message), backgroundColor: AppColors.error),
      );
    } catch (e) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Gagal membuka ${channel.label}: $e'),
          backgroundColor: AppColors.error,
        ),
      );
    }
  }

  Future<void> _handleNudgeDebtor({
    required BuildContext context,
    required WidgetRef ref,
    required String householdId,
    required String debtId,
    required String debtorName,
  }) async {
    try {
      await ref
          .read(urunanApiClientProvider)
          .sendDebtNudge(householdId: householdId, debtId: debtId);
      if (!context.mounted) return;
      ScaffoldMessenger.of(context)
        ..clearSnackBars()
        ..showSnackBar(
          SnackBar(
            content: Text('Pengingat push sopan telah dikirim ke $debtorName.'),
          ),
        );
    } on Failure catch (e) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(context)
        ..clearSnackBars()
        ..showSnackBar(
          SnackBar(content: Text(e.message), backgroundColor: AppColors.error),
        );
    } catch (e) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(context)
        ..clearSnackBars()
        ..showSnackBar(
          SnackBar(
            content: Text('Gagal mengirim pengingat: $e'),
            backgroundColor: AppColors.error,
          ),
        );
    }
  }
}

class _ExpenseHeaderCard extends StatelessWidget {
  final ExpenseEntity expense;
  final AppStatusType aggregateStatus;

  const _ExpenseHeaderCard({
    required this.expense,
    required this.aggregateStatus,
  });

  @override
  Widget build(BuildContext context) {
    return AppCard(
      padding: const EdgeInsets.all(AppSpacing.cardPadding),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  expense.title,
                  style: const TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w700,
                    color: AppColors.onSurface,
                  ),
                ),
              ),
              const SizedBox(width: AppSpacing.sm),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  AppStatusChip(status: aggregateStatus),
                  if (expense.hasPendingWrites) ...[
                    const SizedBox(height: 4),
                    const AppStatusChip(status: AppStatusType.menungguSinkron),
                  ],
                ],
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.sm),
          Text(
            CurrencyFormatter.formatRupiah(expense.amountTotal),
            style: const TextStyle(
              fontSize: 30,
              fontWeight: FontWeight.w700,
              color: AppColors.onSurface,
              fontFeatures: [FontFeature.tabularFigures()],
            ),
          ),
          const SizedBox(height: AppSpacing.sm),
          Text(
            'Dibayar oleh ${expense.payerName} • ${expense.category.label}',
            style: const TextStyle(
              fontSize: 13,
              color: AppColors.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            DateFormatter.formatDateTime(expense.createdAt),
            style: const TextStyle(
              fontSize: 12,
              color: AppColors.onSurfaceVariant,
            ),
          ),
          if (expense.storeName != null && expense.storeName!.isNotEmpty) ...[
            const SizedBox(height: 4),
            Text(
              'Toko: ${expense.storeName}',
              style: const TextStyle(
                fontSize: 13,
                color: AppColors.onSurfaceVariant,
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _ParticipantSettlementTile extends StatelessWidget {
  final String displayName;
  final int share;
  final bool isPayer;
  final DebtEntity? debt;
  final String currentUserUid;
  final bool isBusy;
  final VoidCallback? onMarkPaid;
  final VoidCallback? onConfirmSettled;
  final VoidCallback? onRemind;
  final VoidCallback? onNudge;

  const _ParticipantSettlementTile({
    required this.displayName,
    required this.share,
    required this.isPayer,
    required this.debt,
    required this.currentUserUid,
    required this.isBusy,
    this.onMarkPaid,
    this.onConfirmSettled,
    this.onRemind,
    this.onNudge,
  });

  @override
  Widget build(BuildContext context) {
    final canMarkPaid =
        debt != null && debt!.isUnpaid && debt!.fromUid == currentUserUid;
    final canConfirm =
        debt != null &&
        debt!.isAwaitingConfirmation &&
        debt!.toUid == currentUserUid &&
        debt!.fromUid != currentUserUid;

    return AppCard(
      padding: const EdgeInsets.all(AppSpacing.md),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      isPayer ? '$displayName (Pembayar)' : displayName,
                      style: const TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                        color: AppColors.onSurface,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      CurrencyFormatter.formatRupiah(share),
                      style: const TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                        color: AppColors.primary,
                        fontFeatures: [FontFeature.tabularFigures()],
                      ),
                    ),
                  ],
                ),
              ),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  _buildStatusBadge(),
                  if (debt?.hasPendingWrites == true) ...[
                    const SizedBox(height: 4),
                    const AppStatusChip(status: AppStatusType.menungguSinkron),
                  ],
                ],
              ),
            ],
          ),
          if (canMarkPaid) ...[
            const SizedBox(height: AppSpacing.md),
            SizedBox(
              width: double.infinity,
              height: 48,
              child: FilledButton.icon(
                onPressed: isBusy ? null : onMarkPaid,
                icon: const Icon(Icons.payments_outlined, size: 18),
                label: const Text('Saya Sudah Bayar'),
              ),
            ),
          ],
          if (canConfirm) ...[
            const SizedBox(height: AppSpacing.md),
            SizedBox(
              width: double.infinity,
              height: 48,
              child: FilledButton.icon(
                onPressed: isBusy ? null : onConfirmSettled,
                icon: const Icon(Icons.check_circle_outline, size: 18),
                label: const Text('Konfirmasi Diterima'),
              ),
            ),
          ],
          if (onRemind != null) ...[
            const SizedBox(height: AppSpacing.sm),
            SizedBox(
              width: double.infinity,
              height: 48,
              child: OutlinedButton.icon(
                onPressed: isBusy ? null : onRemind,
                icon: const Icon(Icons.chat_outlined, size: 18),
                label: const Text('Ingatkan Sopan'),
              ),
            ),
          ],
          if (onNudge != null) ...[
            const SizedBox(height: AppSpacing.sm),
            SizedBox(
              width: double.infinity,
              height: 48,
              child: OutlinedButton.icon(
                onPressed: isBusy ? null : onNudge,
                icon: const Icon(Icons.notifications_active_outlined, size: 18),
                label: const Text('Kirim Nudge'),
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildStatusBadge() {
    if (isPayer) {
      return const AppStatusChip(
        status: AppStatusType.lunas,
        customLabel: 'Pembayar',
      );
    }
    if (debt == null) {
      return const AppStatusChip(
        status: AppStatusType.lunas,
        customLabel: 'Rp 0',
      );
    }
    switch (debt!.status) {
      case DebtStatus.belumBayar:
        return const AppStatusChip(status: AppStatusType.belumBayar);
      case DebtStatus.menungguKonfirmasi:
        return const AppStatusChip(status: AppStatusType.menunggu);
      case DebtStatus.lunas:
        return const AppStatusChip(status: AppStatusType.lunas);
    }
  }
}

class _ReceiptPreviewCard extends ConsumerWidget {
  final ({String householdId, String transactionId}) args;
  final String expenseTitle;

  const _ReceiptPreviewCard({required this.args, required this.expenseTitle});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final urlAsync = ref.watch(receiptDownloadUrlProvider(args));

    return urlAsync.when(
      loading: () => const AppCard(
        padding: EdgeInsets.all(AppSpacing.cardPadding),
        child: SizedBox(
          height: 140,
          child: Center(child: AppLoadingIndicator()),
        ),
      ),
      error: (_, _) => AppCard(
        padding: const EdgeInsets.all(AppSpacing.cardPadding),
        child: _ReceiptUnavailable(
          message: 'Foto struk belum berhasil dimuat.',
          onRetry: () => ref.invalidate(receiptDownloadUrlProvider(args)),
        ),
      ),
      data: (url) {
        if (url == null || url.isEmpty) {
          return AppCard(
            padding: const EdgeInsets.all(AppSpacing.cardPadding),
            child: _ReceiptUnavailable(
              message: 'Foto struk belum tersedia atau sedang disinkronkan.',
              onRetry: () => ref.invalidate(receiptDownloadUrlProvider(args)),
            ),
          );
        }

        return AppCard(
          padding: const EdgeInsets.all(AppSpacing.sm),
          onTap: () => _showZoomDialog(context, url),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Semantics(
                label: 'Foto struk belanja $expenseTitle',
                image: true,
                child: ClipRRect(
                  borderRadius: const BorderRadius.all(
                    Radius.circular(AppRadius.md),
                  ),
                  child: SizedBox(
                    height: 180,
                    child: Image.network(
                      url,
                      fit: BoxFit.cover,
                      loadingBuilder: (context, child, progress) {
                        if (progress == null) return child;
                        return const Center(child: AppLoadingIndicator());
                      },
                      errorBuilder: (context, error, stackTrace) => Center(
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: const [
                            Icon(
                              Icons.receipt_long_outlined,
                              size: 32,
                              color: AppColors.onSurfaceVariant,
                            ),
                            SizedBox(height: 6),
                            Text(
                              'Pratinjau struk belum dapat ditampilkan',
                              style: TextStyle(
                                fontSize: 12,
                                color: AppColors.onSurfaceVariant,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(height: AppSpacing.xs),
              SizedBox(
                height: 48,
                child: TextButton.icon(
                  onPressed: () => _showZoomDialog(context, url),
                  icon: const Icon(Icons.zoom_in, size: 18),
                  label: const Text('Perbesar Foto Struk'),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  void _showZoomDialog(BuildContext context, String url) {
    showDialog<void>(
      context: context,
      builder: (context) =>
          _ReceiptZoomDialog(imageUrl: url, expenseTitle: expenseTitle),
    );
  }
}

class _ReceiptUnavailable extends StatelessWidget {
  final String message;
  final VoidCallback onRetry;

  const _ReceiptUnavailable({required this.message, required this.onRetry});

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        const Icon(
          Icons.image_not_supported_outlined,
          size: 32,
          color: AppColors.onSurfaceVariant,
        ),
        const SizedBox(height: AppSpacing.sm),
        Text(
          message,
          textAlign: TextAlign.center,
          style: const TextStyle(
            fontSize: 13,
            color: AppColors.onSurfaceVariant,
          ),
        ),
        const SizedBox(height: AppSpacing.sm),
        OutlinedButton.icon(
          style: OutlinedButton.styleFrom(minimumSize: const Size(120, 48)),
          onPressed: onRetry,
          icon: const Icon(Icons.refresh, size: 18),
          label: const Text('Muat Ulang'),
        ),
      ],
    );
  }
}

class _ReceiptZoomDialog extends StatelessWidget {
  final String imageUrl;
  final String expenseTitle;

  const _ReceiptZoomDialog({
    required this.imageUrl,
    required this.expenseTitle,
  });

  @override
  Widget build(BuildContext context) {
    return Dialog(
      insetPadding: const EdgeInsets.all(AppSpacing.lg),
      shape: const RoundedRectangleBorder(borderRadius: AppRadius.dialogRadius),
      backgroundColor: AppColors.onSurface,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.md,
              vertical: AppSpacing.xs,
            ),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    'Struk: $expenseTitle',
                    style: const TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w600,
                      color: AppColors.onPrimary,
                    ),
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                IconButton(
                  tooltip: 'Tutup pratinjau struk',
                  color: AppColors.onPrimary,
                  constraints: const BoxConstraints(
                    minWidth: 48,
                    minHeight: 48,
                  ),
                  onPressed: () => Navigator.of(context).pop(),
                  icon: const Icon(Icons.close),
                ),
              ],
            ),
          ),
          Flexible(
            child: Semantics(
              label: 'Pratinjau diperbesar foto struk $expenseTitle',
              image: true,
              child: InteractiveViewer(
                minScale: 1.0,
                maxScale: 4.0,
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxHeight: 460),
                  child: Image.network(
                    imageUrl,
                    fit: BoxFit.contain,
                    errorBuilder: (context, error, stackTrace) => const Padding(
                      padding: EdgeInsets.all(AppSpacing.xxl),
                      child: Text(
                        'Gambar struk tidak dapat dimuat.',
                        style: TextStyle(color: AppColors.onPrimary),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(height: AppSpacing.sm),
        ],
      ),
    );
  }
}

class _TelephonyChannelSheet extends StatelessWidget {
  final String debtorName;

  const _TelephonyChannelSheet({required this.debtorName});

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.pageMargin),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Ingatkan $debtorName dengan Sopan',
              style: const TextStyle(
                fontSize: 17,
                fontWeight: FontWeight.w700,
                color: AppColors.onSurface,
              ),
            ),
            const SizedBox(height: 4),
            const Text(
              'Aplikasi tujuan terbuka dengan pesan sopan siap kirim. Anda tetap menekan kirim sendiri.',
              style: TextStyle(fontSize: 13, color: AppColors.onSurfaceVariant),
            ),
            const SizedBox(height: AppSpacing.md),
            ListTile(
              minVerticalPadding: 12,
              leading: const Icon(
                Icons.chat_outlined,
                color: AppColors.primary,
              ),
              title: const Text('Kirim via WhatsApp'),
              subtitle: const Text('Pesan pengingat sopan terisi otomatis'),
              onTap: () => Navigator.of(context).pop(ReminderChannel.whatsapp),
            ),
            const Divider(height: 1, color: AppColors.border),
            ListTile(
              minVerticalPadding: 12,
              leading: const Icon(Icons.sms_outlined, color: AppColors.info),
              title: const Text('Kirim via SMS'),
              subtitle: const Text('Cadangan bila WhatsApp tidak tersedia'),
              onTap: () => Navigator.of(context).pop(ReminderChannel.sms),
            ),
            const Divider(height: 1, color: AppColors.border),
            ListTile(
              minVerticalPadding: 12,
              leading: const Icon(
                Icons.call_outlined,
                color: AppColors.onSurface,
              ),
              title: const Text('Hubungi via Telepon'),
              onTap: () => Navigator.of(context).pop(ReminderChannel.phone),
            ),
          ],
        ),
      ),
    );
  }
}
