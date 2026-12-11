import 'dart:async';
import 'dart:ui';

import 'package:geocoding/geocoding.dart';
import 'package:geolocator/geolocator.dart';

import '../../../../core/errors/failures.dart';
import '../../domain/usecases/suggest_store_name_usecase.dart';

abstract class LocationStoreSuggestionService {
  Future<StoreLocationSuggestion> suggestStoreFromCurrentLocation();
}

class GeolocatorStoreSuggestionService
    implements LocationStoreSuggestionService {
  final SuggestStoreNameUseCase _useCase;
  final Geocoding? _geocoding;

  const GeolocatorStoreSuggestionService({
    SuggestStoreNameUseCase useCase = const SuggestStoreNameUseCase(),
    Geocoding? geocoding,
  }) : _useCase = useCase,
       _geocoding = geocoding;

  @override
  Future<StoreLocationSuggestion> suggestStoreFromCurrentLocation() async {
    try {
      final serviceEnabled = await Geolocator.isLocationServiceEnabled();
      if (!serviceEnabled) {
        throw const ValidationFailure(
          'Layanan lokasi (GPS) sedang mati. Anda tetap bisa mengisi nama toko secara manual.',
        );
      }

      var permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
      }
      if (permission == LocationPermission.denied) {
        throw const ValidationFailure(
          'Izin lokasi ditolak. Isi nama toko secara manual atau izinkan akses lokasi.',
        );
      }
      if (permission == LocationPermission.deniedForever) {
        throw const ValidationFailure(
          'Izin lokasi ditolak permanen di pengaturan perangkat. Isi nama toko secara manual.',
        );
      }

      final position = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.medium,
          timeLimit: Duration(seconds: 8),
        ),
      );

      final geocoding =
          _geocoding ?? Geocoding(locale: const Locale('id', 'ID'));
      final placemarks = await geocoding
          .placemarkFromCoordinates(position.latitude, position.longitude)
          .timeout(const Duration(seconds: 8));

      for (final place in placemarks) {
        final suggestion = _useCase.fromPlacemarkParts(
          name: place.name,
          street: place.thoroughfare?.isNotEmpty == true
              ? place.thoroughfare
              : place.street,
          subLocality: place.subLocality,
          locality: place.locality,
        );
        if (suggestion != null) {
          return suggestion;
        }
      }

      throw const ServerFailure(
        'Alamat sekitar belum teridentifikasi. Silakan ketik nama toko secara manual.',
      );
    } on Failure {
      rethrow;
    } on TimeoutException {
      throw const NetworkFailure(
        'Pencarian lokasi kehabisan waktu. Silakan isi nama toko secara manual.',
      );
    } on LocationServiceDisabledException {
      throw const ValidationFailure(
        'Layanan lokasi (GPS) sedang mati. Anda tetap bisa mengisi nama toko secara manual.',
      );
    } on PermissionDeniedException {
      throw const ValidationFailure(
        'Izin lokasi ditolak. Isi nama toko secara manual atau izinkan akses lokasi.',
      );
    } catch (_) {
      throw const ServerFailure(
        'Lokasi gagal dibaca saat ini. Anda tetap bisa mengisi nama toko secara manual.',
      );
    }
  }
}
