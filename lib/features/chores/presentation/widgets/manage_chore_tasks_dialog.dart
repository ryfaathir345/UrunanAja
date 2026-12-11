import 'package:flutter/material.dart';

import '../../../../core/errors/failures.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_radius.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../domain/usecases/generate_weekly_rotation_usecase.dart';

/// Dialog pengelolaan daftar tugas piket kustom khusus Koordinator (DEC-021 / OPN-003 Opsi B).
class ManageChoreTasksDialog extends StatefulWidget {
  final List<String> initialTasks;

  const ManageChoreTasksDialog({super.key, required this.initialTasks});

  static Future<List<String>?> show({
    required BuildContext context,
    required List<String> currentTasks,
  }) {
    return showDialog<List<String>>(
      context: context,
      builder: (context) => ManageChoreTasksDialog(initialTasks: currentTasks),
    );
  }

  @override
  State<ManageChoreTasksDialog> createState() => _ManageChoreTasksDialogState();
}

class _ManageChoreTasksDialogState extends State<ManageChoreTasksDialog> {
  static const _useCase = GenerateWeeklyRotationUseCase();

  late List<TextEditingController> _controllers;
  String? _errorText;

  @override
  void initState() {
    super.initState();
    final seed = widget.initialTasks.isEmpty
        ? GenerateWeeklyRotationUseCase.defaultTasks
        : widget.initialTasks;
    _controllers = seed.map((t) => TextEditingController(text: t)).toList();
  }

  @override
  void dispose() {
    for (final c in _controllers) {
      c.dispose();
    }
    super.dispose();
  }

  void _addTaskField() {
    if (_controllers.length >= GenerateWeeklyRotationUseCase.maxTaskCount) {
      setState(() {
        _errorText = 'Maksimal 12 jenis tugas piket per rumah.';
      });
      return;
    }
    setState(() {
      _controllers.add(TextEditingController());
      _errorText = null;
    });
  }

  void _removeTaskField(int index) {
    if (_controllers.length <= 1) {
      setState(() {
        _errorText = 'Minimal harus ada 1 jenis tugas piket.';
      });
      return;
    }
    setState(() {
      final removed = _controllers.removeAt(index);
      removed.dispose();
      _errorText = null;
    });
  }

  void _resetToDefault() {
    setState(() {
      for (final c in _controllers) {
        c.dispose();
      }
      _controllers = GenerateWeeklyRotationUseCase.defaultTasks
          .map((t) => TextEditingController(text: t))
          .toList();
      _errorText = null;
    });
  }

  void _save() {
    try {
      final raw = _controllers.map((c) => c.text).toList();
      final validated = _useCase.validateTasks(raw);
      Navigator.of(context).pop(validated);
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
        'Kelola Daftar Tugas Piket',
        style: TextStyle(
          fontSize: 18,
          fontWeight: FontWeight.w700,
          color: AppColors.onSurface,
        ),
      ),
      content: SizedBox(
        width: double.maxFinite,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Koordinator dapat menambah, mengubah, atau menghapus tugas (3-40 karakter).',
                style: TextStyle(
                  fontSize: 13,
                  color: AppColors.onSurfaceVariant,
                ),
              ),
              const SizedBox(height: AppSpacing.md),
              ...List.generate(_controllers.length, (index) {
                return Padding(
                  padding: const EdgeInsets.only(bottom: AppSpacing.sm),
                  child: Row(
                    children: [
                      Expanded(
                        child: TextField(
                          controller: _controllers[index],
                          decoration: InputDecoration(
                            labelText: 'Tugas ${index + 1}',
                            hintText: 'Contoh: Kuras bak mandi',
                            contentPadding: const EdgeInsets.symmetric(
                              horizontal: AppSpacing.md,
                              vertical: 12,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 4),
                      IconButton(
                        tooltip: 'Hapus tugas ${index + 1}',
                        constraints: const BoxConstraints(
                          minWidth: 48,
                          minHeight: 48,
                        ),
                        onPressed: () => _removeTaskField(index),
                        icon: const Icon(
                          Icons.delete_outline,
                          color: AppColors.error,
                        ),
                      ),
                    ],
                  ),
                );
              }),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  OutlinedButton.icon(
                    style: OutlinedButton.styleFrom(
                      minimumSize: const Size(120, 48),
                    ),
                    onPressed: _addTaskField,
                    icon: const Icon(Icons.add, size: 18),
                    label: const Text('Tambah Tugas'),
                  ),
                  TextButton(
                    style: TextButton.styleFrom(
                      minimumSize: const Size(100, 48),
                    ),
                    onPressed: _resetToDefault,
                    child: const Text('Reset Baku (4)'),
                  ),
                ],
              ),
              if (_errorText != null) ...[
                const SizedBox(height: AppSpacing.sm),
                Row(
                  children: [
                    const Icon(
                      Icons.error_outline,
                      size: 16,
                      color: AppColors.error,
                    ),
                    const SizedBox(width: 6),
                    Expanded(
                      child: Text(
                        _errorText!,
                        style: const TextStyle(
                          fontSize: 12,
                          color: AppColors.onError,
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          style: TextButton.styleFrom(minimumSize: const Size(80, 48)),
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Batal'),
        ),
        FilledButton(
          style: FilledButton.styleFrom(minimumSize: const Size(100, 48)),
          onPressed: _save,
          child: const Text('Simpan'),
        ),
      ],
    );
  }
}
