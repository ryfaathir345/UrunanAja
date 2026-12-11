import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../shared/widgets/app_card.dart';
import '../../../../shared/widgets/app_primary_button.dart';
import '../../../../shared/widgets/app_text_field.dart';
import '../../../auth/presentation/providers/auth_provider.dart';
import '../providers/household_provider.dart';

enum HouseholdSetupMode { create, join }

class HouseholdSetupScreen extends ConsumerStatefulWidget {
  final HouseholdSetupMode initialMode;

  const HouseholdSetupScreen({
    super.key,
    this.initialMode = HouseholdSetupMode.create,
  });

  @override
  ConsumerState<HouseholdSetupScreen> createState() =>
      _HouseholdSetupScreenState();
}

class _HouseholdSetupScreenState extends ConsumerState<HouseholdSetupScreen> {
  late HouseholdSetupMode _mode;

  // Controllers
  final _nameController = TextEditingController();
  final _displayNameController = TextEditingController();
  final _codeController = TextEditingController();
  final _codeFocusNode = FocusNode();

  String? _nameError;
  String? _codeErrorMessage;

  @override
  void initState() {
    super.initState();
    _mode = widget.initialMode;
    // Pre-fill nama pengguna dari akun yang sedang login
    final currentUser = ref.read(authNotifierProvider).asData?.value;
    if (currentUser?.displayName != null &&
        currentUser!.displayName!.isNotEmpty) {
      _displayNameController.text = currentUser.displayName!;
    }
  }

  @override
  void dispose() {
    _nameController.dispose();
    _displayNameController.dispose();
    _codeController.dispose();
    _codeFocusNode.dispose();
    super.dispose();
  }

  Future<void> _handleCreate() async {
    final name = _nameController.text.trim();
    if (name.length < 3 || name.length > 40) {
      setState(() {
        _nameError = 'Nama rumah harus memiliki 3 hingga 40 karakter';
      });
      return;
    }

    setState(() => _nameError = null);
    final user = ref.read(authNotifierProvider).asData?.value;
    final displayName = _displayNameController.text.trim().isNotEmpty
        ? _displayNameController.text.trim()
        : (user?.displayName ?? 'Koordinator');

    try {
      await ref
          .read(householdNotifierProvider.notifier)
          .createHousehold(name: name, userDisplayName: displayName);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Rumah kontrakan berhasil dibuat!'),
          backgroundColor: AppColors.success,
        ),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(e.toString()), backgroundColor: AppColors.error),
      );
    }
  }

  Future<void> _handleJoin() async {
    final code = _codeController.text.trim().toUpperCase();
    if (code.length != 6) {
      setState(() {
        _codeErrorMessage = 'Kode undangan harus tepat 6 karakter';
      });
      return;
    }

    setState(() => _codeErrorMessage = null);
    final user = ref.read(authNotifierProvider).asData?.value;
    final displayName = _displayNameController.text.trim().isNotEmpty
        ? _displayNameController.text.trim()
        : (user?.displayName ?? 'Anggota');

    try {
      await ref
          .read(householdNotifierProvider.notifier)
          .joinHousehold(inviteCode: code, userDisplayName: displayName);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Berhasil bergabung ke rumah kontrakan!'),
          backgroundColor: AppColors.success,
        ),
      );
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _codeErrorMessage = e.toString().replaceAll('Exception: ', '');
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final householdState = ref.watch(householdNotifierProvider);
    final isLoading = householdState.isLoading;

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: const Text('Setup Rumah'),
        automaticallyImplyLeading: false,
        actions: [
          TextButton.icon(
            onPressed: isLoading
                ? null
                : () async {
                    await ref.read(authNotifierProvider.notifier).signOut();
                  },
            icon: const Icon(Icons.logout, size: 18, color: AppColors.error),
            label: const Text(
              'Keluar',
              style: TextStyle(
                color: AppColors.error,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.pageMargin,
            vertical: AppSpacing.md,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Header Title & Subtitle (Figma: Satu langkah lagi)
              const Text(
                'Satu langkah lagi',
                style: TextStyle(
                  fontSize: 26,
                  fontWeight: FontWeight.w700,
                  color: AppColors.onSurface,
                ),
              ),
              const SizedBox(height: 4),
              const Text(
                'Pilih bagaimana kamu ingin terhubung dengan kontrakan.',
                style: TextStyle(
                  fontSize: 14,
                  color: AppColors.onSurfaceVariant,
                ),
              ),
              const SizedBox(height: AppSpacing.xl),

              // Option 1: Buat rumah baru
              _buildOptionCard(
                mode: HouseholdSetupMode.create,
                icon: Icons.home_outlined,
                title: 'Buat rumah baru',
                subtitle: 'Sebagai koordinator pencatat',
                isSelected: _mode == HouseholdSetupMode.create,
                enabled: !isLoading,
                onTap: () {
                  setState(() {
                    _mode = HouseholdSetupMode.create;
                    _codeErrorMessage = null;
                  });
                },
              ),
              const SizedBox(height: AppSpacing.md),

              // Option 2: Gabung rumah
              _buildOptionCard(
                mode: HouseholdSetupMode.join,
                icon: Icons.vpn_key_outlined,
                title: 'Gabung rumah',
                subtitle: 'Gunakan 6 digit kode undangan',
                isSelected: _mode == HouseholdSetupMode.join,
                enabled: !isLoading,
                onTap: () {
                  setState(() {
                    _mode = HouseholdSetupMode.join;
                    _nameError = null;
                  });
                },
              ),
              const SizedBox(height: AppSpacing.xl),

              // Error Banner (Khusus Gabung Rumah)
              if (_mode == HouseholdSetupMode.join &&
                  _codeErrorMessage != null) ...[
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 10,
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.errorContainer,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: AppColors.errorBorder, width: 1),
                  ),
                  child: Row(
                    children: [
                      const Icon(
                        Icons.error_outline,
                        color: AppColors.error,
                        size: 20,
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          _codeErrorMessage!,
                          style: const TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                            color: AppColors.onError,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: AppSpacing.lg),
              ],

              // Content Form Sesuai Mode
              if (_mode == HouseholdSetupMode.create) ...[
                AppTextField(
                  label: 'Nama kontrakan',
                  hint: 'Contoh: Kontrakan Gajayana 14',
                  controller: _nameController,
                  errorText: _nameError,
                  enabled: !isLoading,
                ),
                const SizedBox(height: AppSpacing.md),
                AppTextField(
                  label: 'Nama panggilan kamu',
                  hint: 'Nama kamu di grup kontrakan',
                  controller: _displayNameController,
                  enabled: !isLoading,
                ),
                const SizedBox(height: AppSpacing.xxl),
                AppPrimaryButton(
                  label: 'Buat rumah',
                  isLoading: isLoading,
                  onPressed: isLoading ? null : _handleCreate,
                ),
              ] else ...[
                const Text(
                  'Kode undangan 6 karakter',
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                    color: AppColors.onSurface,
                  ),
                ),
                const SizedBox(height: AppSpacing.sm),

                // 6-Character Visual Code Input Boxes (Figma SCR-03)
                GestureDetector(
                  onTap: () => _codeFocusNode.requestFocus(),
                  child: Stack(
                    alignment: Alignment.center,
                    children: [
                      // Hidden TextField for system keyboard input
                      Opacity(
                        opacity: 0.0,
                        child: TextField(
                          controller: _codeController,
                          focusNode: _codeFocusNode,
                          maxLength: 6,
                          keyboardType: TextInputType.text,
                          textCapitalization: TextCapitalization.characters,
                          inputFormatters: [
                            FilteringTextInputFormatter.allow(
                              RegExp(r'[a-zA-Z0-9]'),
                            ),
                          ],
                          onChanged: (val) {
                            setState(() {
                              if (_codeErrorMessage != null) {
                                _codeErrorMessage = null;
                              }
                            });
                          },
                        ),
                      ),
                      // 6 Visual Character Boxes
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: List.generate(6, (index) {
                          final text = _codeController.text.toUpperCase();
                          final char = index < text.length ? text[index] : '';
                          final isCurrent = index == text.length;
                          final hasError = _codeErrorMessage != null;

                          return Container(
                            width: 52,
                            height: 60,
                            decoration: BoxDecoration(
                              color: AppColors.surface,
                              borderRadius: BorderRadius.circular(14),
                              border: Border.all(
                                color: hasError
                                    ? AppColors.error
                                    : isCurrent
                                    ? AppColors.primary
                                    : AppColors.border,
                                width: isCurrent ? 2.0 : 1.2,
                              ),
                            ),
                            alignment: Alignment.center,
                            child: Text(
                              char,
                              style: TextStyle(
                                fontSize: 24,
                                fontWeight: FontWeight.w700,
                                color: hasError
                                    ? AppColors.error
                                    : AppColors.onSurface,
                              ),
                            ),
                          );
                        }),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: AppSpacing.sm),
                const Text(
                  'Minta kode dari koordinator rumahmu',
                  style: TextStyle(
                    fontSize: 12,
                    color: AppColors.onSurfaceVariant,
                  ),
                ),
                const SizedBox(height: AppSpacing.lg),
                AppTextField(
                  label: 'Nama panggilan kamu',
                  hint: 'Nama kamu di grup kontrakan',
                  controller: _displayNameController,
                  enabled: !isLoading,
                ),
                const SizedBox(height: AppSpacing.xxl),
                AppPrimaryButton(
                  label: 'Gabung',
                  isLoading: isLoading,
                  onPressed: isLoading ? null : _handleJoin,
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildOptionCard({
    required HouseholdSetupMode mode,
    required IconData icon,
    required String title,
    required String subtitle,
    required bool isSelected,
    required bool enabled,
    required VoidCallback onTap,
  }) {
    return AppCard(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      onTap: enabled ? onTap : null,
      border: Border.all(
        color: isSelected ? AppColors.primary : AppColors.border,
        width: isSelected ? 1.5 : 1.0,
      ),
      color: isSelected
          ? AppColors.primaryContainer.withValues(alpha: 0.3)
          : AppColors.surface,
      child: Row(
        children: [
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              color: isSelected
                  ? AppColors.primaryContainer
                  : AppColors.background,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(
              icon,
              color: isSelected
                  ? AppColors.primary
                  : AppColors.onSurfaceVariant,
              size: 24,
            ),
          ),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                    color: AppColors.onSurface,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  subtitle,
                  style: const TextStyle(
                    fontSize: 12,
                    color: AppColors.onSurfaceVariant,
                  ),
                ),
              ],
            ),
          ),
          Container(
            width: 24,
            height: 24,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: isSelected ? AppColors.primary : Colors.transparent,
              border: Border.all(
                color: isSelected ? AppColors.primary : AppColors.border,
                width: 2,
              ),
            ),
            child: isSelected
                ? const Icon(Icons.check, size: 16, color: Colors.white)
                : null,
          ),
        ],
      ),
    );
  }
}
