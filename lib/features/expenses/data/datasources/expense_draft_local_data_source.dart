import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

class ExpenseDraftData {
  final String amountText;
  final String title;
  final String storeName;
  final String categoryLabel;
  final String splitModeValue;
  final String? payerUid;
  final List<String> selectedEqualUids;
  final Map<String, String> customShares;

  const ExpenseDraftData({
    required this.amountText,
    required this.title,
    required this.storeName,
    required this.categoryLabel,
    required this.splitModeValue,
    this.payerUid,
    this.selectedEqualUids = const [],
    this.customShares = const {},
  });

  bool get hasMeaningfulContent =>
      amountText.trim().isNotEmpty ||
      title.trim().isNotEmpty ||
      storeName.trim().isNotEmpty ||
      customShares.values.any((v) => v.trim().isNotEmpty && v.trim() != '0');

  Map<String, dynamic> toJson() => {
    'amountText': amountText,
    'title': title,
    'storeName': storeName,
    'categoryLabel': categoryLabel,
    'splitModeValue': splitModeValue,
    'payerUid': payerUid,
    'selectedEqualUids': selectedEqualUids,
    'customShares': customShares,
  };

  factory ExpenseDraftData.fromJson(Map<String, dynamic> json) {
    final rawEqual = (json['selectedEqualUids'] as List<dynamic>? ?? [])
        .map((e) => e.toString())
        .toList();
    final rawCustom = (json['customShares'] as Map<String, dynamic>? ?? {}).map(
      (k, v) => MapEntry(k, v.toString()),
    );

    return ExpenseDraftData(
      amountText: json['amountText'] as String? ?? '',
      title: json['title'] as String? ?? '',
      storeName: json['storeName'] as String? ?? '',
      categoryLabel: json['categoryLabel'] as String? ?? 'Makanan',
      splitModeValue: json['splitModeValue'] as String? ?? 'equal',
      payerUid: json['payerUid'] as String?,
      selectedEqualUids: rawEqual,
      customShares: rawCustom,
    );
  }
}

abstract class ExpenseDraftStorage {
  Future<ExpenseDraftData?> loadDraft(String householdId);
  Future<void> saveDraft(String householdId, ExpenseDraftData draft);
  Future<void> clearDraft(String householdId);
}

class SharedPreferencesExpenseDraftStorage implements ExpenseDraftStorage {
  static String _key(String householdId) => 'expense_draft_$householdId';

  @override
  Future<ExpenseDraftData?> loadDraft(String householdId) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString(_key(householdId));
      if (raw == null || raw.isEmpty) return null;
      final decoded = jsonDecode(raw) as Map<String, dynamic>;
      final draft = ExpenseDraftData.fromJson(decoded);
      return draft.hasMeaningfulContent ? draft : null;
    } catch (_) {
      return null;
    }
  }

  @override
  Future<void> saveDraft(String householdId, ExpenseDraftData draft) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      if (!draft.hasMeaningfulContent) {
        await prefs.remove(_key(householdId));
        return;
      }
      await prefs.setString(_key(householdId), jsonEncode(draft.toJson()));
    } catch (_) {
      // Abaikan kegagalan penyimpanan lokal pada platform tanpa prefs
    }
  }

  @override
  Future<void> clearDraft(String householdId) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.remove(_key(householdId));
    } catch (_) {
      // Abaikan
    }
  }
}
