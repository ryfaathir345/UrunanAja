import 'package:flutter_test/flutter_test.dart';
import 'package:urunanaja/features/expenses/domain/usecases/suggest_store_name_usecase.dart';

void main() {
  const useCase = SuggestStoreNameUseCase();

  group('SuggestStoreNameUseCase (P1-4 & DEC-008)', () {
    test('menyusun saran nama toko + jalan dengan rapi tanpa duplikasi', () {
      final result = useCase.fromPlacemarkParts(
        name: 'Indomaret Melati',
        street: 'Jl. Melati No. 12',
        subLocality: 'Coblong',
        locality: 'Bandung',
      );

      expect(result, isNotNull);
      expect(result!.primarySuggestion, 'Indomaret Melati, Jl. Melati No. 12');
      expect(result.alternatives, contains('Indomaret Melati'));
      expect(result.alternatives, contains('Jl. Melati No. 12'));
      expect(result.areaLabel, 'Coblong, Bandung');
    });

    test('menyaring plus code, angka murni, dan Unnamed Road', () {
      final result = useCase.fromPlacemarkParts(
        name: '7P5V+XX8',
        street: 'Unnamed Road',
        subLocality: 'Lebakgede',
        locality: 'Bandung',
      );

      expect(result, isNotNull);
      expect(result!.primarySuggestion, 'Area Lebakgede, Bandung');
      expect(result.alternatives, isEmpty);
    });

    test('mengembalikan null jika seluruh bagian lokasi tidak bermakna', () {
      final result = useCase.fromPlacemarkParts(
        name: '7P5V+XX8',
        street: '12345',
        subLocality: '',
        locality: '   ',
      );

      expect(result, isNull);
    });
  });
}
