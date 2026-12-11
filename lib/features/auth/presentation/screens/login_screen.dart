import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_radius.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../shared/widgets/app_primary_button.dart';
import '../../../../shared/widgets/app_secondary_button.dart';
import '../../../../shared/widgets/app_text_field.dart';
import '../providers/auth_provider.dart';

class LoginScreen extends ConsumerStatefulWidget {
  final bool initialIsRegister;

  const LoginScreen({super.key, this.initialIsRegister = false});

  @override
  ConsumerState<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends ConsumerState<LoginScreen> {
  late bool _isRegister;

  // Controllers
  final _nameController = TextEditingController();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  final _confirmPasswordController = TextEditingController();

  // Visibility toggles
  bool _obscurePassword = true;
  bool _obscureConfirmPassword = true;

  // Validation error messages
  String? _nameError;
  String? _emailError;
  String? _passwordError;
  String? _confirmPasswordError;

  @override
  void initState() {
    super.initState();
    _isRegister = widget.initialIsRegister;
  }

  @override
  void dispose() {
    _nameController.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    _confirmPasswordController.dispose();
    super.dispose();
  }

  bool _validateEmail(String email) {
    final emailRegex = RegExp(
      r'^[a-zA-Z0-9._%+-]+@[a-zA-Z0-9.-]+\.[a-zA-Z]{2,}$',
    );
    return emailRegex.hasMatch(email);
  }

  bool _validateForm() {
    bool isValid = true;
    setState(() {
      _nameError = null;
      _emailError = null;
      _passwordError = null;
      _confirmPasswordError = null;

      final email = _emailController.text.trim();
      final password = _passwordController.text;

      if (_isRegister) {
        final name = _nameController.text.trim();
        if (name.isEmpty) {
          _nameError = 'Nama lengkap wajib diisi';
          isValid = false;
        }
      }

      if (email.isEmpty) {
        _emailError = 'Email wajib diisi';
        isValid = false;
      } else if (!_validateEmail(email)) {
        _emailError = 'Format email tidak valid';
        isValid = false;
      }

      if (password.isEmpty) {
        _passwordError = 'Kata sandi wajib diisi';
        isValid = false;
      } else if (password.length < 8) {
        _passwordError = 'Kata sandi minimal 8 karakter';
        isValid = false;
      }

      if (_isRegister) {
        final confirmPassword = _confirmPasswordController.text;
        if (confirmPassword.isEmpty) {
          _confirmPasswordError = 'Konfirmasi kata sandi wajib diisi';
          isValid = false;
        } else if (confirmPassword != password) {
          _confirmPasswordError = 'Konfirmasi kata sandi tidak cocok';
          isValid = false;
        }
      }
    });

    return isValid;
  }

  Future<void> _handleSubmit() async {
    if (!_validateForm()) return;

    final email = _emailController.text.trim();
    final password = _passwordController.text;

    try {
      if (_isRegister) {
        final name = _nameController.text.trim();
        await ref
            .read(authNotifierProvider.notifier)
            .registerWithEmailAndPassword(
              name: name,
              email: email,
              password: password,
            );
      } else {
        await ref
            .read(authNotifierProvider.notifier)
            .signInWithEmailAndPassword(email: email, password: password);
      }
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(e.toString()), backgroundColor: AppColors.error),
      );
    }
  }

  Future<void> _handleGoogleSignIn() async {
    try {
      await ref.read(authNotifierProvider.notifier).signInWithGoogle();
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(e.toString()), backgroundColor: AppColors.error),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final authState = ref.watch(authNotifierProvider);
    final isLoading = authState.isLoading;

    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.pageMargin,
            ),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const SizedBox(height: AppSpacing.lg),

                // Brand Pill Header
                Center(
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 6,
                    ),
                    decoration: BoxDecoration(
                      color: AppColors.primaryContainer,
                      borderRadius: BorderRadius.circular(AppRadius.full),
                    ),
                    child: const Text(
                      'URUNANAJA',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        color: AppColors.primary,
                        letterSpacing: 1.2,
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: AppSpacing.md),

                // Title & Subtitle
                Text(
                  _isRegister ? 'Daftar Akun Baru' : 'Masuk ke Rumah Kost',
                  style: const TextStyle(
                    fontSize: 24,
                    fontWeight: FontWeight.w700,
                    color: AppColors.onSurface,
                  ),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: AppSpacing.xs),
                Text(
                  _isRegister
                      ? 'Kelola patungan dan piket rumah kontrakan bersama teman'
                      : 'Lanjutkan untuk mengelola keuangan dan piket kontrakan',
                  style: const TextStyle(
                    fontSize: 13,
                    color: AppColors.onSurfaceVariant,
                  ),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: AppSpacing.xl),

                // Segmented Tab Selector (Masuk vs Daftar Akun)
                Container(
                  height: 48,
                  padding: const EdgeInsets.all(4),
                  decoration: BoxDecoration(
                    color: AppColors.border.withValues(alpha: 0.5),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        child: GestureDetector(
                          onTap: isLoading
                              ? null
                              : () {
                                  if (_isRegister) {
                                    setState(() {
                                      _isRegister = false;
                                      _nameError = null;
                                      _emailError = null;
                                      _passwordError = null;
                                      _confirmPasswordError = null;
                                    });
                                  }
                                },
                          child: Container(
                            decoration: BoxDecoration(
                              color: !_isRegister
                                  ? AppColors.surface
                                  : Colors.transparent,
                              borderRadius: BorderRadius.circular(8),
                              boxShadow: !_isRegister
                                  ? [
                                      BoxShadow(
                                        color: Colors.black.withValues(
                                          alpha: 0.05,
                                        ),
                                        blurRadius: 4,
                                        offset: const Offset(0, 1),
                                      ),
                                    ]
                                  : null,
                            ),
                            alignment: Alignment.center,
                            child: Text(
                              'Masuk',
                              style: TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.w600,
                                color: !_isRegister
                                    ? AppColors.primary
                                    : AppColors.onSurfaceVariant,
                              ),
                            ),
                          ),
                        ),
                      ),
                      Expanded(
                        child: GestureDetector(
                          onTap: isLoading
                              ? null
                              : () {
                                  if (!_isRegister) {
                                    setState(() {
                                      _isRegister = true;
                                      _nameError = null;
                                      _emailError = null;
                                      _passwordError = null;
                                      _confirmPasswordError = null;
                                    });
                                  }
                                },
                          child: Container(
                            decoration: BoxDecoration(
                              color: _isRegister
                                  ? AppColors.surface
                                  : Colors.transparent,
                              borderRadius: BorderRadius.circular(8),
                              boxShadow: _isRegister
                                  ? [
                                      BoxShadow(
                                        color: Colors.black.withValues(
                                          alpha: 0.05,
                                        ),
                                        blurRadius: 4,
                                        offset: const Offset(0, 1),
                                      ),
                                    ]
                                  : null,
                            ),
                            alignment: Alignment.center,
                            child: Text(
                              'Daftar Akun',
                              style: TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.w600,
                                color: _isRegister
                                    ? AppColors.primary
                                    : AppColors.onSurfaceVariant,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: AppSpacing.xl),

                // Form Fields
                if (_isRegister) ...[
                  AppTextField(
                    label: 'Nama Lengkap',
                    hint: 'Contoh: Bima Prasetyo',
                    controller: _nameController,
                    errorText: _nameError,
                    enabled: !isLoading,
                  ),
                  const SizedBox(height: AppSpacing.md),
                ],

                AppTextField(
                  label: 'Email',
                  hint: 'nama@email.com',
                  controller: _emailController,
                  errorText: _emailError,
                  keyboardType: TextInputType.emailAddress,
                  enabled: !isLoading,
                ),
                const SizedBox(height: AppSpacing.md),

                AppTextField(
                  label: 'Kata Sandi',
                  hint: 'Minimal 8 karakter',
                  controller: _passwordController,
                  errorText: _passwordError,
                  obscureText: _obscurePassword,
                  enabled: !isLoading,
                  suffixIcon: IconButton(
                    icon: Icon(
                      _obscurePassword
                          ? Icons.visibility_off_outlined
                          : Icons.visibility_outlined,
                      color: AppColors.onSurfaceVariant,
                    ),
                    tooltip: _obscurePassword
                        ? 'Tampilkan kata sandi'
                        : 'Sembunyikan kata sandi',
                    onPressed: () {
                      setState(() {
                        _obscurePassword = !_obscurePassword;
                      });
                    },
                  ),
                ),

                if (_isRegister) ...[
                  const SizedBox(height: AppSpacing.md),
                  AppTextField(
                    label: 'Ulangi Kata Sandi',
                    hint: 'Masukkan kembali kata sandi',
                    controller: _confirmPasswordController,
                    errorText: _confirmPasswordError,
                    obscureText: _obscureConfirmPassword,
                    enabled: !isLoading,
                    suffixIcon: IconButton(
                      icon: Icon(
                        _obscureConfirmPassword
                            ? Icons.visibility_off_outlined
                            : Icons.visibility_outlined,
                        color: AppColors.onSurfaceVariant,
                      ),
                      tooltip: _obscureConfirmPassword
                          ? 'Tampilkan kata sandi'
                          : 'Sembunyikan kata sandi',
                      onPressed: () {
                        setState(() {
                          _obscureConfirmPassword = !_obscureConfirmPassword;
                        });
                      },
                    ),
                  ),
                ],

                const SizedBox(height: AppSpacing.xl),

                // Submit Button
                AppPrimaryButton(
                  label: _isRegister ? 'Daftar Sekarang' : 'Masuk Sekarang',
                  isLoading: isLoading,
                  onPressed: isLoading ? null : _handleSubmit,
                ),

                if (!_isRegister) ...[
                  const SizedBox(height: AppSpacing.md),
                  // Google Sign In Option
                  AppSecondaryButton(
                    label: 'Masuk dengan Google',
                    icon: Icons.g_mobiledata_rounded,
                    isLoading: isLoading,
                    onPressed: isLoading ? null : _handleGoogleSignIn,
                  ),
                ],

                const SizedBox(height: AppSpacing.lg),

                // Switch Form Prompt
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(
                      _isRegister
                          ? 'Sudah memiliki akun?'
                          : 'Belum memiliki akun?',
                      style: const TextStyle(
                        fontSize: 13,
                        color: AppColors.onSurfaceVariant,
                      ),
                    ),
                    TextButton(
                      onPressed: isLoading
                          ? null
                          : () {
                              setState(() {
                                _isRegister = !_isRegister;
                                _nameError = null;
                                _emailError = null;
                                _passwordError = null;
                                _confirmPasswordError = null;
                              });
                            },
                      child: Text(
                        _isRegister ? 'Masuk' : 'Daftar',
                        style: const TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                          color: AppColors.primary,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: AppSpacing.lg),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
