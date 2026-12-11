import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/errors/failures.dart';
import '../../../../core/network/network_status_service.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_radius.dart';
import '../../../../core/theme/app_spacing.dart';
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
import '../../domain/entities/chore_entity.dart';
import '../../domain/usecases/generate_weekly_rotation_usecase.dart';
import '../providers/chore_provider.dart';
import '../widgets/manage_chore_tasks_dialog.dart';

class ChoresScreen extends ConsumerStatefulWidget {
  const ChoresScreen({super.key});

  @override
  ConsumerState<ChoresScreen> createState() => _ChoresScreenState();
}

class _ChoresScreenState extends ConsumerState<ChoresScreen> {
  int _rotationOffset = 0;

  @override
  Widget build(BuildContext context) {
    final user = ref.watch(authNotifierProvider).asData?.value;
    final hid = user?.householdId;
    final weekWindow = ref.watch(currentWeekWindowProvider);

    if (hid == null || user == null) {
      return Scaffold(
        appBar: AppBar(title: const Text('Jadwal Piket')),
        body: const AppErrorState(
          message: 'Data rumah tidak ditemukan. Silakan masuk kembali.',
        ),
      );
    }

    final householdAsync = ref.watch(currentHouseholdStreamProvider(hid));
    final membersAsync = ref.watch(currentHouseholdMembersStreamProvider(hid));
    final choresArgs = (householdId: hid, weekKey: weekWindow.weekKey);
    final choresAsync = ref.watch(weeklyChoresStreamProvider(choresArgs));
    final actionState = ref.watch(choreActionNotifierProvider);

    final household = householdAsync.asData?.value;
    final members =
        membersAsync.asData?.value ?? const <HouseholdMemberEntity>[];
    final currentMember = members.where((m) => m.uid == user.id).firstOrNull;
    final isCoordinator =
        (currentMember?.isCoordinator ?? false) ||
        household?.createdBy == user.id;

    final effectiveTasks = (household?.choreTasks.isNotEmpty ?? false)
        ? household!.choreTasks
        : GenerateWeeklyRotationUseCase.defaultTasks;

    final chores = choresAsync.asData?.value ?? const <ChoreEntity>[];
    final isOffline = ref.watch(isOnlineProvider).asData?.value == false;
    final hasPendingWrites = chores.any((c) => c.hasPendingWrites);
    final isFromCache = chores.any((c) => c.isFromCache);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Jadwal Piket'),
        actions: [
          if (isCoordinator) ...[
            IconButton(
              icon: const Icon(Icons.edit_note_outlined),
              tooltip: 'Kelola Daftar Tugas',
              onPressed: actionState.isLoading
                  ? null
                  : () => _handleManageTasks(
                      householdId: hid,
                      currentTasks: effectiveTasks,
                      members: members,
                      existingChores: chores,
                    ),
            ),
            IconButton(
              icon: const Icon(Icons.refresh),
              tooltip: 'Buat Ulang Rotasi',
              onPressed: actionState.isLoading || members.isEmpty
                  ? null
                  : () => _handleRotateSchedule(
                      householdId: hid,
                      members: members,
                      tasks: effectiveTasks,
                      existingChores: chores,
                    ),
            ),
          ],
        ],
      ),
      body: choresAsync.when(
        loading: () => const Center(child: AppLoadingIndicator()),
        error: (_, _) => AppErrorState(
          message: 'Jadwal piket belum berhasil dimuat.',
          onRetry: () => ref.invalidate(weeklyChoresStreamProvider(choresArgs)),
        ),
        data: (items) {
          if (items.isEmpty) {
            return SingleChildScrollView(
              padding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.pageMargin,
                vertical: AppSpacing.lg,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  SyncStatusBanner(
                    isOffline: isOffline,
                    isFromCache: isFromCache,
                    hasPendingWrites: hasPendingWrites,
                  ),
                  AppEmptyState(
                    icon: Icons.cleaning_services_outlined,
                    title: 'Jadwal piket minggu ini belum dibuat.',
                    description: isCoordinator
                        ? 'Buat jadwal rotasi otomatis berdasarkan urutan bergabung anggota rumah.'
                        : 'Minta koordinator rumah untuk membuat jadwal rotasi mingguan.',
                    actionLabel: isCoordinator && members.isNotEmpty
                        ? 'Buat Jadwal Minggu Ini'
                        : null,
                    onActionPressed: isCoordinator && members.isNotEmpty
                        ? () => _generateInitialSchedule(
                            householdId: hid,
                            members: members,
                            tasks: effectiveTasks,
                            existingChores: items,
                          )
                        : null,
                  ),
                ],
              ),
            );
          }

          final activeChore = _pickHeroChore(items, user.id);
          final canCompleteHero =
              !activeChore.isCompleted &&
              (activeChore.assigneeUid == user.id || isCoordinator);

          return SingleChildScrollView(
            padding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.pageMargin,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const SizedBox(height: AppSpacing.md),
                SyncStatusBanner(
                  isOffline: isOffline,
                  isFromCache: isFromCache,
                  hasPendingWrites: hasPendingWrites,
                ),
                _HeroChoreCard(
                  chore: activeChore,
                  currentUserUid: user.id,
                  canComplete: canCompleteHero,
                  isBusy: actionState.isLoading,
                  onMarkCompleted: () => _handleCompleteChore(
                    chore: activeChore,
                    actorUid: user.id,
                    isCoordinator: isCoordinator,
                  ),
                ),
                const SizedBox(height: AppSpacing.xl),
                AppSectionHeader(
                  title: 'Jadwal Mingguan Rotasi',
                  subtitle:
                      'Periode: ${DateFormatter.formatShortDate(weekWindow.weekStart)} - ${DateFormatter.formatShortDate(weekWindow.weekEnd)}',
                ),
                const SizedBox(height: AppSpacing.xs),
                ...items.map((chore) {
                  final canCompleteItem =
                      !chore.isCompleted &&
                      (chore.assigneeUid == user.id || isCoordinator);

                  return Padding(
                    padding: const EdgeInsets.only(bottom: AppSpacing.sm),
                    child: _ChoreListItem(
                      chore: chore,
                      isCurrentUser: chore.assigneeUid == user.id,
                      canComplete: canCompleteItem,
                      isBusy: actionState.isLoading,
                      onMarkCompleted: () => _handleCompleteChore(
                        chore: chore,
                        actorUid: user.id,
                        isCoordinator: isCoordinator,
                      ),
                    ),
                  );
                }),
                const SizedBox(height: 88),
              ],
            ),
          );
        },
      ),
    );
  }

  ChoreEntity _pickHeroChore(List<ChoreEntity> items, String currentUid) {
    final myPending = items
        .where((c) => c.assigneeUid == currentUid && !c.isCompleted)
        .firstOrNull;
    if (myPending != null) return myPending;

    final anyPending = items.where((c) => !c.isCompleted).firstOrNull;
    return anyPending ?? items.first;
  }

  Future<void> _generateInitialSchedule({
    required String householdId,
    required List<HouseholdMemberEntity> members,
    required List<String> tasks,
    required List<ChoreEntity> existingChores,
  }) async {
    try {
      await ref
          .read(choreActionNotifierProvider.notifier)
          .generateOrRotateSchedule(
            householdId: householdId,
            members: members,
            tasks: tasks,
            existingChores: existingChores,
            rotationOffset: _rotationOffset,
          );
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Jadwal piket minggu ini berhasil dibuat.'),
        ),
      );
    } catch (e) {
      _showError(e);
    }
  }

  Future<void> _handleRotateSchedule({
    required String householdId,
    required List<HouseholdMemberEntity> members,
    required List<String> tasks,
    required List<ChoreEntity> existingChores,
  }) async {
    final confirmed = await AppConfirmationDialog.show(
      context: context,
      title: 'Buat Ulang Rotasi Minggu Ini?',
      message: 'Urutan penanggung jawab piket minggu berjalan akan digeser ke anggota berikutnya.',
      confirmLabel: 'Ya, Rotasi Ulang',
    );
    if (confirmed != true || !mounted) return;

    final nextOffset = _rotationOffset + 1;
    try {
      await ref
          .read(choreActionNotifierProvider.notifier)
          .generateOrRotateSchedule(
            householdId: householdId,
            members: members,
            tasks: tasks,
            existingChores: existingChores,
            rotationOffset: nextOffset,
          );
      if (!mounted) return;
      setState(() => _rotationOffset = nextOffset);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Jadwal rotasi piket berhasil diperbarui.'),
        ),
      );
    } catch (e) {
      _showError(e);
    }
  }

  Future<void> _handleManageTasks({
    required String householdId,
    required List<String> currentTasks,
    required List<HouseholdMemberEntity> members,
    required List<ChoreEntity> existingChores,
  }) async {
    final updated = await ManageChoreTasksDialog.show(
      context: context,
      currentTasks: currentTasks,
    );
    if (updated == null || !mounted) return;

    try {
      await ref
          .read(choreActionNotifierProvider.notifier)
          .updateCustomTasks(
            householdId: householdId,
            rawTasks: updated,
            members: members,
            existingChores: existingChores,
            rotationOffset: _rotationOffset,
          );
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Daftar tugas piket & jadwal minggu ini diperbarui.'),
        ),
      );
    } catch (e) {
      _showError(e);
    }
  }

  Future<void> _handleCompleteChore({
    required ChoreEntity chore,
    required String actorUid,
    required bool isCoordinator,
  }) async {
    final confirmed = await AppConfirmationDialog.show(
      context: context,
      title: 'Tandai Piket Selesai?',
      message: 'Konfirmasi bahwa tugas "${chore.task}" telah diselesaikan.',
      confirmLabel: 'Ya, Selesai',
    );
    if (confirmed != true || !mounted) return;

    try {
      await ref
          .read(choreActionNotifierProvider.notifier)
          .markCompleted(
            chore: chore,
            actorUid: actorUid,
            isCoordinator: isCoordinator,
          );
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Tugas "${chore.task}" ditandai selesai.')),
      );
    } catch (e) {
      _showError(e);
    }
  }

  void _showError(Object error) {
    if (!mounted) return;
    final message = error is Failure ? error.message : error.toString();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message), backgroundColor: AppColors.error),
    );
  }
}

class _HeroChoreCard extends StatelessWidget {
  final ChoreEntity chore;
  final String currentUserUid;
  final bool canComplete;
  final bool isBusy;
  final VoidCallback onMarkCompleted;

  const _HeroChoreCard({
    required this.chore,
    required this.currentUserUid,
    required this.canComplete,
    required this.isBusy,
    required this.onMarkCompleted,
  });

  @override
  Widget build(BuildContext context) {
    final isMine = chore.assigneeUid == currentUserUid;
    final statusLabel = chore.isCompleted
        ? 'Selesai'
        : (isMine ? 'Giliran Saya' : 'Aktif');

    return AppCard(
      color: AppColors.onSurface,
      borderRadius: const BorderRadius.all(Radius.circular(AppRadius.card)),
      padding: const EdgeInsets.all(AppSpacing.cardPadding),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Expanded(
                child: Text(
                  'PIKET HARI INI',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: AppColors.darkHighlightTeal,
                    letterSpacing: 0.5,
                  ),
                ),
              ),
              AppStatusChip(
                status: chore.isCompleted
                    ? AppStatusType.lunas
                    : AppStatusType.menunggu,
                customLabel: statusLabel,
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.sm),
          Text(
            chore.task,
            style: const TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.w700,
              color: AppColors.onPrimary,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            isMine
                ? 'Penanggung Jawab: ${chore.assigneeName} (Saya)'
                : 'Penanggung Jawab: ${chore.assigneeName}',
            style: const TextStyle(fontSize: 13, color: AppColors.darkSubtitle),
          ),
          const SizedBox(height: AppSpacing.md),
          SizedBox(
            height: 48,
            child: FilledButton.icon(
              onPressed: (!canComplete || isBusy) ? null : onMarkCompleted,
              style: FilledButton.styleFrom(
                minimumSize: const Size(48, 48),
                backgroundColor: AppColors.primary,
                foregroundColor: AppColors.onPrimary,
                disabledBackgroundColor: AppColors.onPrimary.withValues(
                  alpha: 0.14,
                ),
                disabledForegroundColor: AppColors.darkSubtitle,
                shape: const RoundedRectangleBorder(
                  borderRadius: BorderRadius.all(Radius.circular(12)),
                ),
              ),
              icon: const Icon(Icons.check, size: 18),
              label: Text(
                chore.isCompleted ? 'Sudah Selesai' : 'Tandai Selesai',
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _ChoreListItem extends StatelessWidget {
  final ChoreEntity chore;
  final bool isCurrentUser;
  final bool canComplete;
  final bool isBusy;
  final VoidCallback onMarkCompleted;

  const _ChoreListItem({
    required this.chore,
    required this.isCurrentUser,
    required this.canComplete,
    required this.isBusy,
    required this.onMarkCompleted,
  });

  @override
  Widget build(BuildContext context) {
    return AppCard(
      onTap: (canComplete && !isBusy) ? onMarkCompleted : null,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      child: Row(
        children: [
          Container(
            width: 48,
            height: 48,
            decoration: BoxDecoration(
              color: chore.isCompleted
                  ? AppColors.successContainer
                  : AppColors.background,
              borderRadius: BorderRadius.circular(10),
              border: Border.all(
                color: chore.isCompleted
                    ? AppColors.successBorder
                    : AppColors.border,
              ),
            ),
            child: Center(
              child: Text(
                '#${chore.slotIndex + 1}',
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                  color: chore.isCompleted
                      ? AppColors.onSuccess
                      : AppColors.onSurface,
                ),
              ),
            ),
          ),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  chore.task,
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                    color: AppColors.onSurface,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  isCurrentUser
                      ? '${chore.assigneeName} (Saya)'
                      : chore.assigneeName,
                  style: const TextStyle(
                    fontSize: 12,
                    color: AppColors.onSurfaceVariant,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: AppSpacing.xs),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              AppStatusChip(
                status: chore.isCompleted
                    ? AppStatusType.lunas
                    : AppStatusType.menunggu,
                customLabel: chore.isCompleted ? 'Selesai' : 'Giliran',
              ),
              if (chore.hasPendingWrites) ...[
                const SizedBox(height: 4),
                const AppStatusChip(status: AppStatusType.menungguSinkron),
              ],
            ],
          ),
        ],
      ),
    );
  }
}
