import 'dart:async';
import 'package:date_your_love/core/network/api_client.dart';
import 'package:date_your_love/featured/splash/repository/update_location_repo.dart';
import 'package:date_your_love/services/service_locator.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:geolocator/geolocator.dart';
import 'package:permission_handler/permission_handler.dart';

final locationRepositoryProvider = Provider<LocationRepository>((ref) {
  return LocationRepository(sl<ApiClient>());
});

enum LocationSyncStatus {
  success,
  permissionDenied,
  permissionPermanentlyDenied,
  serviceDisabled,
  error,
}

class LocationSyncNotifier extends AsyncNotifier<LocationSyncStatus?> {
  bool _hasAttemptedThisSession = false;

  @override
  FutureOr<LocationSyncStatus?> build() => null;

  Future<void> syncCurrentLocation({bool force = false}) async {
    if (_hasAttemptedThisSession && !force) return;
    _hasAttemptedThisSession = true;

    state = const AsyncLoading();

    try {
      // --- Permission check ---
      var permission = await Permission.locationWhenInUse.status;

      if (permission.isPermanentlyDenied) {
        state = const AsyncData(LocationSyncStatus.permissionPermanentlyDenied);
        return;
      }

      if (!permission.isGranted) {
        permission = await Permission.locationWhenInUse.request();

        if (permission.isPermanentlyDenied) {
          state = const AsyncData(LocationSyncStatus.permissionPermanentlyDenied);
          return;
        }
        if (!permission.isGranted) {
          state = const AsyncData(LocationSyncStatus.permissionDenied);
          return;
        }
      }

      // --- Device location toggle check (this is the "location off" case) ---
      final serviceEnabled = await Geolocator.isLocationServiceEnabled();
      if (!serviceEnabled) {
        state = const AsyncData(LocationSyncStatus.serviceDisabled);
        return;
      }

      // --- Fetch + send to backend ---
      final position = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.medium,
        ),
      );

      final repo = ref.read(locationRepositoryProvider);
      await repo.updateLocation(lat: position.latitude, lng: position.longitude);

      state = const AsyncData(LocationSyncStatus.success);
    } catch (_) {
      state = const AsyncData(LocationSyncStatus.error);
    }
  }


  Future<void> recheckOnResume() async {
    await syncCurrentLocation(force: true);
  }


  Future<void> retry() async {
    await syncCurrentLocation(force: true);
  }
}

final locationSyncProvider =
AsyncNotifierProvider<LocationSyncNotifier, LocationSyncStatus?>(
  LocationSyncNotifier.new,
);