import 'dart:async';
import 'package:date_your_love/services/models/location_result.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:geocoding/geocoding.dart';
import 'package:geolocator/geolocator.dart';


enum LocationFailureReason {
  serviceDisabled, // GPS/location toggle is off at the OS level
  permissionDenied,
  permissionDeniedForever,
  unknown,
}

class LocationServiceException implements Exception {
  final String message;
  final LocationFailureReason reason;

  const LocationServiceException(this.message, this.reason);

  @override
  String toString() => message;
}


class LocationService {
  Future<LocationResult> getCurrentLocation() async {
    final serviceEnabled = await Geolocator.isLocationServiceEnabled();
    if (!serviceEnabled) {
      throw const LocationServiceException(
        'Location services are turned off. Please enable GPS to continue.',
        LocationFailureReason.serviceDisabled,
      );
    }

    LocationPermission permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission();
      if (permission == LocationPermission.denied) {
        throw const LocationServiceException(
          'Location permission was denied.',
          LocationFailureReason.permissionDenied,
        );
      }
    }

    if (permission == LocationPermission.deniedForever) {
      throw const LocationServiceException(
        'Location permission is permanently denied. Please enable it from Settings.',
        LocationFailureReason.permissionDeniedForever,
      );
    }

    final position = await Geolocator.getCurrentPosition(
      locationSettings: const LocationSettings(
        accuracy: LocationAccuracy.high,
        timeLimit: Duration(seconds: 15),
      ),
    );

    return _reverseGeocode(position.latitude, position.longitude);
  }

  Future<LocationResult> _reverseGeocode(double lat, double lng) async {
    try {
      final placemarks = await placemarkFromCoordinates(lat, lng);
      if (placemarks.isEmpty) {
        return _fallback(lat, lng);
      }

      final place = placemarks.first;
      final city = place.locality?.isNotEmpty == true
          ? place.locality
          : place.subAdministrativeArea;
      final state = place.administrativeArea;
      final country = place.country;
      final postalCode = place.postalCode;

      final parts = [city, state, country]
          .where((p) => p != null && p.isNotEmpty)
          .join(', ');

      return LocationResult(
        latitude: lat,
        longitude: lng,
        city: city,
        state: state,
        country: country,
        postalCode: postalCode,
        formattedAddress: parts.isNotEmpty ? parts : '$lat, $lng',
      );
    } catch (_) {
      return _fallback(lat, lng);
    }
  }

  LocationResult _fallback(double lat, double lng) => LocationResult(
    latitude: lat,
    longitude: lng,
    formattedAddress: '${lat.toStringAsFixed(4)}, ${lng.toStringAsFixed(4)}',
  );

  /// Opens the app's OS-level settings page — use this as the CTA
  /// when [LocationFailureReason.permissionDeniedForever] is thrown.
  Future<void> openAppSettings() => Geolocator.openAppSettings();

  /// Opens the device's location/GPS settings page — use this as
  /// the CTA when [LocationFailureReason.serviceDisabled] is thrown.
  Future<void> openLocationSettings() => Geolocator.openLocationSettings();
}


final locationServiceProvider = Provider<LocationService>((ref) {
  return LocationService();
});

class LocationNotifier extends AsyncNotifier<LocationResult?> {
  @override
  FutureOr<LocationResult?> build() => null;

  Future<void> fetchCurrentLocation() async {
    state = const AsyncLoading();
    final service = ref.read(locationServiceProvider);
    state = await AsyncValue.guard(() => service.getCurrentLocation());
  }

  void clear() => state = const AsyncData(null);
}

final locationProvider = AsyncNotifierProvider<LocationNotifier, LocationResult?>(
  LocationNotifier.new,
);
