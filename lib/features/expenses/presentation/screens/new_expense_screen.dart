import 'dart:async';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';

import '../../../../app/router/route_constants.dart';
import '../../../../core/errors/failures.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_radius.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/utils/currency_formatter.dart';
import '../../../../core/utils/image_compressor.dart';
import '../../../../shared/widgets/app_card.dart';
import '../../../../shared/widgets/app_primary_button.dart';
import '../../../../shared/widgets/app_text_field.dart';
import '../../../auth/presentation/providers/auth_provider.dart';
import '../../../household/domain/entities/household_member_entity.dart';
import '../../../household/presentation/providers/household_provider.dart';
import '../../data/datasources/expense_draft_local_data_source.dart';
import '../../domain/entities/expense_category.dart';
import '../../domain/entities/expense_participant.dart';
import '../../domain/entities/split_mode.dart';
import '../providers/expense_provider.dart';

class NewExpenseScreen extends ConsumerStatefulWidget {
  const NewExpenseScreen({super.key});

  @override
  ConsumerState<NewExpenseScreen> createState() => _NewExpenseScreenState();
}

class _NewExpenseScreenState extends ConsumerState<NewExpenseScreen> {
  final _nominalController = TextEditingController();
  final _titleController = TextEditingController();
  final _storeController = TextEditingController();
  final Map<String, TextEditingController> _customShareControllers = {};

  ExpenseCategory _selectedCategory = ExpenseCategory.makanan;
  SplitMode _splitMode = SplitMode.equal;
  String? _selectedPayerUid;
  final Set<String> _selectedEqualUids = {};

  Uint8List? _compressedReceiptBytes;
  String? _receiptSummary;
  bool _isCompressing = false;
  bool _isFetchingLocation = false;
  String? _locationMessage;
  bool _locationMessageIsError = false;
  List<String> _storeSuggestions = const [];
  String? _validationError;
  bool _draftLoaded = false;
  bool _restoredFromDraft = false;
  Timer? _draftSaveTimer;

  @override
  void initState() {
    super.initState();
    _nominalController.addListener(_onFormChanged);
    _titleController.addListener(_scheduleDraftSave);
    _storeController.addListener(_scheduleDraftSave);
  }

  void _onFormChanged() {
    _scheduleDraftSave();
    if (mounted) {
      setState(() => _validationError = null);
    }
  }

  void _scheduleDraftSave() {
    final hid = ref.read(authNotifierProvider).asData?.value?.householdId;
    if (hid == null || !_draftLoaded) return;

    _draftSaveTimer?.cancel();
    _draftSaveTimer = Timer(
      const Duration(milliseconds: 250),
      _persistDraftNow,
    );
  }

  Future<void> _persistDraftNow() async {
    final hid = ref.read(authNotifierProvider).asData?.value?.householdId;
    if (hid == null) return;

    final draft = ExpenseDraftData(
      amountText: _nominalController.text,
      title: _titleController.text,
      storeName: _storeController.text,
      categoryLabel: _selectedCategory.label,
      splitModeValue: _splitMode.value,
      payerUid: _selectedPayerUid,
      selectedEqualUids: _selectedEqualUids.toList(),
      customShares: _customShareControllers.map((k, c) => MapEntry(k, c.text)),
    );
    await ref.read(expenseDraftStorageProvider).saveDraft(hid, draft);
  }

  Future<void> _restoreDraftIfNeeded(String householdId) async {
    if (_draftLoaded) return;
    _draftLoaded = true;
    final draft = await ref
        .read(expenseDraftStorageProvider)
        .loadDraft(householdId);
    if (draft == null || !mounted) return;

    setState(() {
      _nominalController.text = draft.amountText;
      _titleController.text = draft.title;
      _storeController.text = draft.storeName;
      _selectedCategory = ExpenseCategory.fromLabel(draft.categoryLabel);
      _splitMode = SplitMode.fromValue(draft.splitModeValue);
      if (draft.payerUid != null) {
        _selectedPayerUid = draft.payerUid;
      }
      if (draft.selectedEqualUids.isNotEmpty) {
        _selectedEqualUids
          ..clear()
          ..addAll(draft.selectedEqualUids);
      }
      for (final entry in draft.customShares.entries) {
        _customShareControllers
                .putIfAbsent(entry.key, () => TextEditingController())
                .text =
            entry.value;
      }
      _restoredFromDraft = true;
    });
  }

  Future<void> _clearDraftAndReset(String householdId) async {
    _draftSaveTimer?.cancel();
    await ref.read(expenseDraftStorageProvider).clearDraft(householdId);
    if (!mounted) return;
    setState(() {
      _nominalController.clear();
      _titleController.clear();
      _storeController.clear();
      _selectedCategory = ExpenseCategory.makanan;
      _splitMode = SplitMode.equal;
      for (final c in _customShareControllers.values) {
        c.text = '0';
      }
      _restoredFromDraft = false;
      _validationError = null;
    });
  }

  @override
  void dispose() {
    _draftSaveTimer?.cancel();
    _nominalController.removeListener(_onFormChanged);
    _titleController.removeListener(_scheduleDraftSave);
    _storeController.removeListener(_scheduleDraftSave);
    _nominalController.dispose();
    _titleController.dispose();
    _storeController.dispose();
    for (final c in _customShareControllers.values) {
      c.dispose();
    }
    super.dispose();
  }

  void _syncMembers(List<HouseholdMemberEntity> members, String? currentUid) {
    if (members.isEmpty) return;

    if (_selectedPayerUid == null ||
        !members.any((m) => m.uid == _selectedPayerUid)) {
      _selectedPayerUid =
          members.where((m) => m.uid == currentUid).firstOrNull?.uid ??
          members.first.uid;
    }

    if (_selectedEqualUids.isEmpty) {
      _selectedEqualUids.addAll(members.map((m) => m.uid));
    } else if (_selectedPayerUid != null) {
      _selectedEqualUids.add(_selectedPayerUid!);
    }

    for (final member in members) {
      _customShareControllers.putIfAbsent(
        member.uid,
        () => TextEditingController(text: '0'),
      );
    }
  }

  Future<void> _pickAndCompressReceipt(ImageSource source) async {
    try {
      final picker = ImagePicker();
      final picked = await picker.pickImage(source: source);
      if (picked == null) return;

      setState(() {
        _isCompressing = true;
        _validationError = null;
      });

      final rawBytes = await picked.readAsBytes();
      final compressed = await ImageCompressor.compressReceipt(rawBytes);

      if (!mounted) return;
      final sizeKb = (compressed.sizeInBytes / 1024).toStringAsFixed(0);
      setState(() {
        _compressedReceiptBytes = compressed.bytes;
        _receiptSummary =
            'Struk terlampir ($sizeKb KB, ${compressed.width}x${compressed.height} px, ${compressed.elapsed.inMilliseconds} ms)';
        _isCompressing = false;
      });
    } catch (e) {
      if (!mounted) return;
      final msg = e is Failure ? e.message : 'Gagal memproses foto struk.';
      setState(() {
        _isCompressing = false;
        _validationError = msg;
      });
    }
  }

  Future<void> _submit({
    required String householdId,
    required String currentUserUid,
    required List<HouseholdMemberEntity> members,
  }) async {
    final amountTotal = CurrencyFormatter.parseRupiah(_nominalController.text);
    if (amountTotal == null || amountTotal <= 0) {
      setState(() => _validationError = 'Nominal harus lebih dari Rp 0');
      return;
    }

    final payerUid = _selectedPayerUid ?? currentUserUid;
    final participants = _buildParticipants(members, payerUid);

    try {
      final created = await ref
          .read(expenseActionNotifierProvider.notifier)
          .createExpense(
            householdId: householdId,
            title: _titleController.text,
            amountTotal: amountTotal,
            category: _selectedCategory,
            storeName: _storeController.text,
            payerUid: payerUid,
            createdBy: currentUserUid,
            splitMode: _splitMode,
            participants: participants,
            compressedReceiptBytes: _compressedReceiptBytes,
          );
      if (!mounted) return;
      _draftSaveTimer?.cancel();
      await ref.read(expenseDraftStorageProvider).clearDraft(householdId);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Pengeluaran berhasil dicatat.')),
      );
      context.pushReplacement(RouteConstants.expenseDetailPath(created.id));
    } catch (e) {
      if (!mounted) return;
      final message = e is Failure ? e.message : e.toString();
      setState(() => _validationError = message);
    }
  }

  Future<void> _fillStoreFromLocation() async {
    setState(() {
      _isFetchingLocation = true;
      _locationMessage = null;
      _locationMessageIsError = false;
    });

    try {
      final suggestion = await ref
          .read(locationStoreSuggestionServiceProvider)
          .suggestStoreFromCurrentLocation();
      if (!mounted) return;
      _storeController.text = suggestion.primarySuggestion;
      _scheduleDraftSave();
      setState(() {
        _storeSuggestions = [
          suggestion.primarySuggestion,
          ...suggestion.alternatives,
        ];
        _locationMessage = suggestion.areaLabel != null
            ? 'Saran lokasi: ${suggestion.areaLabel}. Tetap bisa diedit manual.'
            : 'Saran lokasi diisi. Anda tetap bisa mengeditnya manual.';
        _locationMessageIsError = false;
      });
    } on Failure catch (e) {
      if (!mounted) return;
      setState(() {
        _locationMessage = e.message;
        _locationMessageIsError = true;
      });
    } finally {
      if (mounted) {
        setState(() => _isFetchingLocation = false);
      }
    }
  }

  List<ExpenseParticipant> _buildParticipants(
    List<HouseholdMemberEntity> members,
    String payerUid,
  ) {
    if (_splitMode == SplitMode.equal) {
      final selectedMembers = members
          .where((m) => _selectedEqualUids.contains(m.uid) || m.uid == payerUid)
          .toList();
      return selectedMembers
          .map(
            (m) => ExpenseParticipant(
              uid: m.uid,
              displayName: m.displayName,
              share: 0,
            ),
          )
          .toList();
    }

    return members.map((m) {
      final raw = _customShareControllers[m.uid]?.text ?? '0';
      final share = CurrencyFormatter.parseRupiah(raw) ?? 0;
      return ExpenseParticipant(
        uid: m.uid,
        displayName: m.displayName,
        share: share,
      );
    }).toList();
  }

  @override
  Widget build(BuildContext context) {
    final user = ref.watch(authNotifierProvider).asData?.value;
    final hid = user?.householdId;
    final membersAsync = hid != null
        ? ref.watch(currentHouseholdMembersStreamProvider(hid))
        : null;
    final members = membersAsync?.asData?.value ?? const [];
    final actionState = ref.watch(expenseActionNotifierProvider);

    _syncMembers(members, user?.id);
    if (hid != null && !_draftLoaded) {
      unawaited(_restoreDraftIfNeeded(hid));
    }

    final parsedAmount =
        CurrencyFormatter.parseRupiah(_nominalController.text) ?? 0;
    final previewParticipants = _computePreview(members, parsedAmount);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Catat Pengeluaran'),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          tooltip: 'Kembali',
          onPressed: () => context.pop(),
        ),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(AppSpacing.pageMargin),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (_restoredFromDraft && hid != null) ...[
              AppCard(
                color: AppColors.primaryContainer,
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSpacing.md,
                  vertical: AppSpacing.xs,
                ),
                child: Row(
                  children: [
                    const Icon(
                      Icons.restore,
                      size: 18,
                      color: AppColors.primaryDark,
                    ),
                    const SizedBox(width: AppSpacing.sm),
                    const Expanded(
                      child: Text(
                        'Draf pengeluaran sebelumnya dipulihkan.',
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w500,
                          color: AppColors.onSurface,
                        ),
                      ),
                    ),
                    TextButton(
                      style: TextButton.styleFrom(
                        minimumSize: const Size(48, 48),
                      ),
                      onPressed: () => _clearDraftAndReset(hid),
                      child: const Text('Hapus'),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: AppSpacing.md),
            ],
            AppTextField(
              label: 'Nominal Pengeluaran (Rp)',
              hint: 'Contoh: 100000',
              controller: _nominalController,
              keyboardType: TextInputType.number,
            ),
            const SizedBox(height: AppSpacing.lg),
            AppTextField(
              label: 'Keperluan / Nama Belanja',
              hint: 'Contoh: Token Listrik & Air Galon',
              controller: _titleController,
            ),
            const SizedBox(height: AppSpacing.lg),
            AppTextField(
              label: 'Nama Toko (Opsional)',
              hint: 'Contoh: Indomaret Jalan Melati',
              controller: _storeController,
            ),
            const SizedBox(height: AppSpacing.xs),
            Align(
              alignment: Alignment.centerLeft,
              child: OutlinedButton.icon(
                style: OutlinedButton.styleFrom(
                  minimumSize: const Size(48, 48),
                  shape: const RoundedRectangleBorder(
                    borderRadius: AppRadius.buttonRadius,
                  ),
                ),
                onPressed: _isFetchingLocation ? null : _fillStoreFromLocation,
                icon: _isFetchingLocation
                    ? const SizedBox(
                        width: 16,
                        height: 16,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Icon(Icons.my_location_outlined, size: 18),
                label: Text(
                  _isFetchingLocation ? 'Mencari Lokasi...' : 'Isi dari Lokasi',
                ),
              ),
            ),
            if (_locationMessage != null) ...[
              const SizedBox(height: AppSpacing.xs),
              Text(
                _locationMessage!,
                style: TextStyle(
                  fontSize: 12,
                  color: _locationMessageIsError
                      ? AppColors.onError
                      : AppColors.onSurfaceVariant,
                ),
              ),
            ],
            if (_storeSuggestions.length > 1) ...[
              const SizedBox(height: AppSpacing.xs),
              Wrap(
                spacing: 8,
                runSpacing: 6,
                children: _storeSuggestions.map((candidate) {
                  return ActionChip(
                    materialTapTargetSize: MaterialTapTargetSize.padded,
                    label: Text(candidate),
                    onPressed: () {
                      _storeController.text = candidate;
                      _scheduleDraftSave();
                    },
                  );
                }).toList(),
              ),
            ],
            const SizedBox(height: AppSpacing.lg),
            const Text(
              'Kategori Pengeluaran',
              style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w600,
                color: AppColors.onSurface,
              ),
            ),
            const SizedBox(height: AppSpacing.sm),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: ExpenseCategory.values.map((category) {
                final isSelected = _selectedCategory == category;
                return ChoiceChip(
                  label: Text(category.label),
                  selected: isSelected,
                  selectedColor: AppColors.primaryContainer,
                  backgroundColor: AppColors.surface,
                  materialTapTargetSize: MaterialTapTargetSize.padded,
                  labelStyle: TextStyle(
                    fontSize: 13,
                    fontWeight: isSelected ? FontWeight.w600 : FontWeight.w400,
                    color: isSelected ? AppColors.primary : AppColors.onSurface,
                  ),
                  side: BorderSide(
                    color: isSelected ? AppColors.primary : AppColors.border,
                    width: isSelected ? 1.5 : 1.0,
                  ),
                  shape: const RoundedRectangleBorder(
                    borderRadius: AppRadius.chipRadius,
                  ),
                  onSelected: (selected) {
                    if (selected) {
                      setState(() => _selectedCategory = category);
                      _scheduleDraftSave();
                    }
                  },
                );
              }).toList(),
            ),
            const SizedBox(height: AppSpacing.lg),
            const Text(
              'Mode Pembagian',
              style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w600,
                color: AppColors.onSurface,
              ),
            ),
            const SizedBox(height: AppSpacing.sm),
            SegmentedButton<SplitMode>(
              segments: const [
                ButtonSegment(
                  value: SplitMode.equal,
                  label: Text('Bagi Rata'),
                  icon: Icon(Icons.group_outlined),
                ),
                ButtonSegment(
                  value: SplitMode.custom,
                  label: Text('Pilih Anggota'),
                  icon: Icon(Icons.tune),
                ),
              ],
              selected: {_splitMode},
              onSelectionChanged: (selection) {
                setState(() {
                  _splitMode = selection.first;
                  _validationError = null;
                });
                _scheduleDraftSave();
              },
            ),
            if (members.isNotEmpty) ...[
              const SizedBox(height: AppSpacing.lg),
              const Text(
                'Dibayar Oleh',
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                  color: AppColors.onSurface,
                ),
              ),
              const SizedBox(height: AppSpacing.sm),
              DropdownButtonFormField<String>(
                initialValue: _selectedPayerUid,
                items: members
                    .map(
                      (m) => DropdownMenuItem(
                        value: m.uid,
                        child: Text(
                          m.uid == user?.id
                              ? '${m.displayName} (Saya)'
                              : m.displayName,
                        ),
                      ),
                    )
                    .toList(),
                onChanged: (value) {
                  if (value != null) {
                    setState(() {
                      _selectedPayerUid = value;
                      _selectedEqualUids.add(value);
                    });
                  }
                },
              ),
              const SizedBox(height: AppSpacing.lg),
              Text(
                _splitMode == SplitMode.equal
                    ? 'Peserta Bagi Rata (Pembayar wajib ikut)'
                    : 'Nominal per Anggota (Pembayar boleh Rp 0)',
                style: const TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                  color: AppColors.onSurface,
                ),
              ),
              const SizedBox(height: AppSpacing.sm),
              if (_splitMode == SplitMode.equal)
                ...members.map((member) {
                  final isPayer = member.uid == _selectedPayerUid;
                  final isChecked =
                      isPayer || _selectedEqualUids.contains(member.uid);
                  return CheckboxListTile(
                    contentPadding: EdgeInsets.zero,
                    value: isChecked,
                    title: Text(
                      isPayer
                          ? '${member.displayName} (Pembayar)'
                          : member.displayName,
                    ),
                    onChanged: isPayer
                        ? null
                        : (checked) {
                            setState(() {
                              if (checked == true) {
                                _selectedEqualUids.add(member.uid);
                              } else {
                                _selectedEqualUids.remove(member.uid);
                              }
                            });
                          },
                  );
                })
              else
                ...members.map((member) {
                  final isPayer = member.uid == _selectedPayerUid;
                  return Padding(
                    padding: const EdgeInsets.only(bottom: AppSpacing.sm),
                    child: AppTextField(
                      label: isPayer
                          ? '${member.displayName} (Pembayar, boleh 0)'
                          : member.displayName,
                      hint: '0',
                      controller: _customShareControllers[member.uid],
                      keyboardType: TextInputType.number,
                      onChanged: (_) => setState(() => _validationError = null),
                    ),
                  );
                }),
              if (previewParticipants.isNotEmpty) ...[
                const SizedBox(height: AppSpacing.md),
                AppCard(
                  padding: const EdgeInsets.all(AppSpacing.md),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Pratinjau Pembagian',
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w700,
                          color: AppColors.onSurface,
                        ),
                      ),
                      const SizedBox(height: AppSpacing.xs),
                      ...previewParticipants.map(
                        (p) => Padding(
                          padding: const EdgeInsets.symmetric(vertical: 2),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Expanded(child: Text(p.displayName)),
                              Text(
                                CurrencyFormatter.formatRupiah(p.share),
                                style: const TextStyle(
                                  fontWeight: FontWeight.w600,
                                  fontFeatures: [FontFeature.tabularFigures()],
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ],
            const SizedBox(height: AppSpacing.lg),
            const Text(
              'Lampirkan Foto Struk (Opsional, maks 500 KB)',
              style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w600,
                color: AppColors.onSurface,
              ),
            ),
            const SizedBox(height: AppSpacing.sm),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: _isCompressing
                        ? null
                        : () => _pickAndCompressReceipt(ImageSource.camera),
                    icon: const Icon(Icons.camera_alt_outlined),
                    label: const Text('Kamera'),
                  ),
                ),
                const SizedBox(width: AppSpacing.sm),
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: _isCompressing
                        ? null
                        : () => _pickAndCompressReceipt(ImageSource.gallery),
                    icon: const Icon(Icons.photo_library_outlined),
                    label: const Text('Galeri'),
                  ),
                ),
              ],
            ),
            if (_isCompressing) ...[
              const SizedBox(height: AppSpacing.sm),
              const LinearProgressIndicator(),
            ] else if (_receiptSummary != null) ...[
              const SizedBox(height: AppSpacing.sm),
              Row(
                children: [
                  const Icon(
                    Icons.check_circle_outline,
                    size: 16,
                    color: AppColors.success,
                  ),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(
                      _receiptSummary!,
                      style: const TextStyle(
                        fontSize: 12,
                        color: AppColors.onSuccess,
                      ),
                    ),
                  ),
                  IconButton(
                    tooltip: 'Hapus struk',
                    icon: const Icon(Icons.close, size: 18),
                    onPressed: () {
                      setState(() {
                        _compressedReceiptBytes = null;
                        _receiptSummary = null;
                      });
                    },
                  ),
                ],
              ),
            ],
            if (_validationError != null) ...[
              const SizedBox(height: AppSpacing.md),
              Row(
                children: [
                  const Icon(
                    Icons.error_outline,
                    size: 18,
                    color: AppColors.error,
                  ),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(
                      _validationError!,
                      style: const TextStyle(
                        fontSize: 13,
                        color: AppColors.onError,
                      ),
                    ),
                  ),
                ],
              ),
            ],
            const SizedBox(height: AppSpacing.xl),
            AppPrimaryButton(
              label: 'Simpan Transaksi',
              isLoading: actionState.isLoading,
              onPressed: (hid == null || user == null || members.isEmpty)
                  ? null
                  : () => _submit(
                      householdId: hid,
                      currentUserUid: user.id,
                      members: members,
                    ),
            ),
            const SizedBox(height: AppSpacing.xl),
          ],
        ),
      ),
    );
  }

  List<ExpenseParticipant> _computePreview(
    List<HouseholdMemberEntity> members,
    int amountTotal,
  ) {
    if (members.isEmpty || amountTotal <= 0 || _selectedPayerUid == null) {
      return const [];
    }
    if (_splitMode == SplitMode.equal) {
      final selected = members
          .where(
            (m) =>
                _selectedEqualUids.contains(m.uid) ||
                m.uid == _selectedPayerUid,
          )
          .toList();
      if (selected.isEmpty) return const [];
      try {
        final result = ref
            .read(calculateSplitUseCaseProvider)
            .calculateEqualSplit(
              amountTotal: amountTotal,
              payerUid: _selectedPayerUid!,
              members: selected
                  .map((m) => (uid: m.uid, displayName: m.displayName))
                  .toList(),
            );
        return result.participants;
      } catch (_) {
        return const [];
      }
    }
    return _buildParticipants(members, _selectedPayerUid!);
  }
}
