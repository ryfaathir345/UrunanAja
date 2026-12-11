class StoreLocationSuggestion {
  final String primarySuggestion;
  final List<String> alternatives;
  final String? areaLabel;

  const StoreLocationSuggestion({
    required this.primarySuggestion,
    this.alternatives = const [],
    this.areaLabel,
  });
}

/// Use case domain murni untuk menyaring dan menyusun saran nama toko/lokasi
/// dari hasil reverse-geocoding perangkat (PRD P1-4, DEC-008).
class SuggestStoreNameUseCase {
  static final RegExp _plusCodePattern = RegExp(
    r'^[A-Z0-9]{4,8}\+[A-Z0-9]{2,4}$',
    caseSensitive: false,
  );
  static final RegExp _numericOnlyPattern = RegExp(r'^[\d\s.,-]+$');

  const SuggestStoreNameUseCase();

  String? _cleanPart(String? raw) {
    if (raw == null) return null;
    final trimmed = raw.trim();
    if (trimmed.isEmpty) return null;
    final lower = trimmed.toLowerCase();
    if (lower == 'unnamed road' || lower == 'jalan tanpa nama') return null;
    if (_plusCodePattern.hasMatch(trimmed)) return null;
    if (_numericOnlyPattern.hasMatch(trimmed)) return null;
    return trimmed;
  }

  StoreLocationSuggestion? fromPlacemarkParts({
    String? name,
    String? street,
    String? subLocality,
    String? locality,
  }) {
    final cleanedName = _cleanPart(name);
    final cleanedStreet = _cleanPart(street);
    final cleanedSubLocality = _cleanPart(subLocality);
    final cleanedLocality = _cleanPart(locality);

    final candidates = <String>[];
    void addCandidate(String? value) {
      if (value == null || value.isEmpty) return;
      final exists = candidates.any(
        (existing) => existing.toLowerCase() == value.toLowerCase(),
      );
      if (!exists) {
        candidates.add(value);
      }
    }

    if (cleanedName != null &&
        cleanedStreet != null &&
        cleanedName.toLowerCase() != cleanedStreet.toLowerCase()) {
      addCandidate('$cleanedName, $cleanedStreet');
    }
    addCandidate(cleanedName);
    addCandidate(cleanedStreet);
    if (cleanedSubLocality != null && cleanedLocality != null) {
      addCandidate('Area $cleanedSubLocality, $cleanedLocality');
    } else {
      addCandidate(cleanedSubLocality ?? cleanedLocality);
    }

    if (candidates.isEmpty) {
      return null;
    }

    final areaParts = [
      cleanedSubLocality,
      cleanedLocality,
    ].whereType<String>().toList();

    return StoreLocationSuggestion(
      primarySuggestion: candidates.first,
      alternatives: candidates.skip(1).take(3).toList(),
      areaLabel: areaParts.isNotEmpty ? areaParts.join(', ') : null,
    );
  }
}
