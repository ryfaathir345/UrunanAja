import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/errors/failures.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_radius.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/utils/phone_validator.dart';
import '../../../../shared/widgets/app_card.dart';
import '../../../../shared/widgets/app_confirmation_dialog.dart';
import '../../../../shared/widgets/app_text_field.dart';
import '../../../../shared/widgets/section_header.dart';
import '../../../auth/presentation/providers/auth_provider.dart';
import '../../../household/presentation/providers/household_provider.dart';

class ProfileScreen extends ConsumerWidget {
  const ProfileScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final authState = ref.watch(authNotifierProvider);
    final user = authState.asData?.value;
    final displayName = user?.displayName ?? 'Bima Prasetyo';
    final email = user?.email ?? 'bima.prasetyo@student.umm.ac.id';
    final initialLetter = displayName.isNotEmpty
        ? displayName[0].toUpperCase()
        : 'U';

    final hid = user?.householdId;
    final householdAsync = hid != null
        ? ref.watch(currentHouseholdStreamProvider(hid))
        : null;
    final membersAsync = hid != null
        ? ref.watch(currentHouseholdMembersStreamProvider(hid))
        : null;

    final householdName =
        householdAsync?.asData?.value?.name ?? 'Kost Gracia 2';
    final inviteCode = householdAsync?.asData?.value?.inviteCode ?? 'MLT8KQ';
    final members = membersAsync?.asData?.value ?? [];
    final memberCount = members.isNotEmpty
        ? members.length
        : 4; // Fallback demo 4 anggota

    final currentMember = members.where((m) => m.uid == user?.id).firstOrNull;
    // Tentukan peran pengguna aktif dalam rumah
    final currentUserRole =
        currentMember?.role.displayName ?? 'Koordinator & Bendahara';
    final currentPhone = currentMember?.phone;

    return Scaffold(
      appBar: AppBar(title: const Text('Profil & Rumah')),
      body: SingleChildScrollView(
        padding: const EdgeInsets.symmetric(horizontal: AppSpacing.pageMargin),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const SizedBox(height: AppSpacing.md),
            // Header Profil
            AppCard(
              padding: const EdgeInsets.all(AppSpacing.cardPadding),
              child: Row(
                children: [
                  CircleAvatar(
                    radius: 28,
                    backgroundColor: AppColors.primaryContainer,
                    child: Text(
                      initialLetter,
                      style: const TextStyle(
                        fontSize: 22,
                        fontWeight: FontWeight.w700,
                        color: AppColors.primary,
                      ),
                    ),
                  ),
                  const SizedBox(width: AppSpacing.md),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          displayName,
                          style: const TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w700,
                            color: AppColors.onSurface,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          email,
                          style: const TextStyle(
                            fontSize: 12,
                            color: AppColors.onSurfaceVariant,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          currentUserRole,
                          style: const TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                            color: AppColors.primary,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: AppSpacing.lg),

            // Informasi Rumah & Kode Undangan
            const AppSectionHeader(title: 'Grup Kontrakan'),
            const SizedBox(height: AppSpacing.xs),
            AppCard(
              padding: const EdgeInsets.all(AppSpacing.cardPadding),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    householdName,
                    style: const TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w700,
                      color: AppColors.onSurface,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    '$memberCount Anggota Aktif',
                    style: const TextStyle(
                      fontSize: 12,
                      color: AppColors.onSurfaceVariant,
                    ),
                  ),
                  const Divider(height: 20, color: AppColors.border),
                  SizedBox(
                    width: double.infinity,
                    child: Wrap(
                      alignment: WrapAlignment.spaceBetween,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      spacing: 12,
                      runSpacing: 12,
                      children: [
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text(
                              'KODE UNDANGAN',
                              style: TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.w600,
                                color: AppColors.onSurfaceVariant,
                              ),
                            ),
                            Text(
                              inviteCode,
                              style: const TextStyle(
                                fontSize: 18,
                                fontWeight: FontWeight.w700,
                                color: AppColors.primary,
                                letterSpacing: 2,
                              ),
                            ),
                          ],
                        ),
                        OutlinedButton.icon(
                          onPressed: () {
                            Clipboard.setData(ClipboardData(text: inviteCode));
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(
                                content: Text(
                                  'Kode undangan $inviteCode disalin ke clipboard!',
                                ),
                              ),
                            );
                          },
                          style: OutlinedButton.styleFrom(
                            minimumSize: const Size(90, 48),
                            shape: const RoundedRectangleBorder(
                              borderRadius: AppRadius.buttonRadius,
                            ),
                          ),
                          icon: const Icon(Icons.copy, size: 16),
                          label: const Text('Salin'),
                        ),
                      ],
                    ),
                  ),
                  if (members.isNotEmpty) ...[
                    const Divider(height: 20, color: AppColors.border),
                    const Text(
                      'DAFTAR ANGGOTA',
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                        color: AppColors.onSurfaceVariant,
                      ),
                    ),
                    const SizedBox(height: 8),
                    ...members.map(
                      (m) => Padding(
                        padding: const EdgeInsets.symmetric(vertical: 4),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Expanded(
                              child: Text(
                                m.displayName,
                                style: const TextStyle(
                                  fontSize: 13,
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                            ),
                            const SizedBox(width: 8),
                            Flexible(
                              child: Text(
                                m.role.displayName,
                                textAlign: TextAlign.end,
                                style: TextStyle(
                                  fontSize: 12,
                                  color: m.isCoordinator
                                      ? AppColors.primary
                                      : AppColors.onSurfaceVariant,
                                  fontWeight: m.isCoordinator
                                      ? FontWeight.w600
                                      : FontWeight.w400,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ),
            const SizedBox(height: AppSpacing.lg),

            // Menu Pengaturan
            const AppSectionHeader(title: 'Pengaturan'),
            const SizedBox(height: AppSpacing.xs),
            AppCard(
              padding: EdgeInsets.zero,
              child: Column(
                children: [
                  ListTile(
                    leading: const Icon(
                      Icons.phone_outlined,
                      color: AppColors.onSurfaceVariant,
                    ),
                    title: const Text('Nomor WhatsApp / Telepon'),
                    subtitle: Text(
                      currentPhone != null && currentPhone.isNotEmpty
                          ? currentPhone
                          : 'Belum diisi (untuk pengingat tagihan)',
                    ),
                    trailing: const Icon(Icons.edit_outlined),
                    onTap: (hid == null || user == null)
                        ? null
                        : () => _showEditPhoneDialog(
                            context: context,
                            ref: ref,
                            householdId: hid,
                            uid: user.id,
                            initialPhone: currentPhone,
                          ),
                  ),
                  const Divider(height: 1, color: AppColors.border),
                  ListTile(
                    leading: const Icon(
                      Icons.notifications_outlined,
                      color: AppColors.onSurfaceVariant,
                    ),
                    title: const Text('Notifikasi Pengingat'),
                    subtitle: const Text('Pengingat tagihan dan piket'),
                    trailing: const Icon(Icons.chevron_right),
                    onTap: () {},
                  ),
                  const Divider(height: 1, color: AppColors.border),
                  ListTile(
                    leading: const Icon(
                      Icons.help_outline,
                      color: AppColors.onSurfaceVariant,
                    ),
                    title: const Text('Bantuan & Panduan'),
                    trailing: const Icon(Icons.chevron_right),
                    onTap: () {},
                  ),
                ],
              ),
            ),
            const SizedBox(height: AppSpacing.xl),

            // Tombol Keluar
            ConstrainedBox(
              constraints: const BoxConstraints(minHeight: 54),
              child: SizedBox(
                width: double.infinity,
                child: OutlinedButton.icon(
                  onPressed: () async {
                    final confirmed = await AppConfirmationDialog.show(
                      context: context,
                      title: 'Keluar Akun',
                      message:
                          'Apakah kamu yakin ingin keluar dari akun UrunanAja?',
                      confirmLabel: 'Ya, Keluar',
                      cancelLabel: 'Batal',
                      isDestructive: true,
                    );

                    if (confirmed == true) {
                      try {
                        await ref.read(authNotifierProvider.notifier).signOut();
                      } catch (e) {
                        if (!context.mounted) return;
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: Text('Gagal keluar akun: $e'),
                            backgroundColor: AppColors.error,
                          ),
                        );
                      }
                    }
                  },
                  style: OutlinedButton.styleFrom(
                    foregroundColor: AppColors.error,
                    side: const BorderSide(
                      color: AppColors.errorBorder,
                      width: 1.5,
                    ),
                    shape: const RoundedRectangleBorder(
                      borderRadius: AppRadius.buttonRadius,
                    ),
                  ),
                  icon: const Icon(Icons.logout, size: 20),
                  label: const Text(
                    'Keluar Akun',
                    style: TextStyle(fontSize: 15, fontWeight: FontWeight.w600),
                  ),
                ),
              ),
            ),
            const SizedBox(height: AppSpacing.xxl),
          ],
        ),
      ),
    );
  }

  Future<void> _showEditPhoneDialog({
    required BuildContext context,
    required WidgetRef ref,
    required String householdId,
    required String uid,
    String? initialPhone,
  }) async {
    final normalized = await showDialog<String>(
      context: context,
      builder: (context) => _EditPhoneDialog(initialPhone: initialPhone),
    );
    if (normalized == null || !context.mounted) return;

    try {
      await ref
          .read(householdNotifierProvider.notifier)
          .updateMemberPhone(
            householdId: householdId,
            uid: uid,
            phone: normalized,
          );
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Nomor telepon $normalized berhasil disimpan.')),
      );
    } catch (e) {
      if (!context.mounted) return;
      final message = e is Failure ? e.message : e.toString();
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(message), backgroundColor: AppColors.error),
      );
    }
  }
}

class _EditPhoneDialog extends StatefulWidget {
  final String? initialPhone;

  const _EditPhoneDialog({this.initialPhone});

  @override
  State<_EditPhoneDialog> createState() => _EditPhoneDialogState();
}

class _EditPhoneDialogState extends State<_EditPhoneDialog> {
  late final TextEditingController _controller;
  String? _errorText;

  @override
  void initState() {
    super.initState();
    _controller = TextEditingController(text: widget.initialPhone ?? '');
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _submit() {
    try {
      final normalized = PhoneValidator.validateAndNormalize(_controller.text);
      Navigator.of(context).pop(normalized);
    } on ValidationFailure catch (e) {
      setState(() => _errorText = e.message);
    }
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      shape: const RoundedRectangleBorder(borderRadius: AppRadius.dialogRadius),
      backgroundColor: AppColors.surface,
      surfaceTintColor: Colors.transparent,
      title: const Text(
        'Nomor WhatsApp / Telepon',
        style: TextStyle(
          fontSize: 18,
          fontWeight: FontWeight.w700,
          color: AppColors.onSurface,
        ),
      ),
      content: AppTextField(
        label: 'Nomor HP Indonesia (08 / +628)',
        hint: 'Contoh: 081234567890',
        controller: _controller,
        keyboardType: TextInputType.phone,
        errorText: _errorText,
        onChanged: (_) {
          if (_errorText != null) setState(() => _errorText = null);
        },
      ),
      actions: [
        TextButton(
          style: TextButton.styleFrom(minimumSize: const Size(80, 48)),
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Batal'),
        ),
        FilledButton(
          style: FilledButton.styleFrom(minimumSize: const Size(100, 48)),
          onPressed: _submit,
          child: const Text('Simpan'),
        ),
      ],
    );
  }
}
