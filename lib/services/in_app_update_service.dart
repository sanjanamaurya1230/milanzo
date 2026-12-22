import 'dart:io';

import 'package:date_your_love/core/utils/logger.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:in_app_update/in_app_update.dart';

class InAppUpdateState {
  final bool isUpdateRequired;
  final bool isChecking;
  final bool isUpdating;
  final int? availableVersionCode;
  final String? errorMessage;

  const InAppUpdateState({
    this.isUpdateRequired = false,
    this.isChecking = false,
    this.isUpdating = false,
    this.availableVersionCode,
    this.errorMessage,
  });

  InAppUpdateState copyWith({
    bool? isUpdateRequired,
    bool? isChecking,
    bool? isUpdating,
    int? availableVersionCode,
    String? errorMessage,
    bool clearError = false,
  }) {
    return InAppUpdateState(
      isUpdateRequired: isUpdateRequired ?? this.isUpdateRequired,
      isChecking: isChecking ?? this.isChecking,
      isUpdating: isUpdating ?? this.isUpdating,
      availableVersionCode: availableVersionCode ?? this.availableVersionCode,
      errorMessage: clearError ? null : (errorMessage ?? this.errorMessage),
    );
  }
}

class InAppUpdateNotifier extends Notifier<InAppUpdateState> {
  bool _checkInFlight = false;

  @override
  InAppUpdateState build() {
    Future.microtask(checkForForceUpdate);
    return const InAppUpdateState();
  }

  /// Checks Google Play for an available update and enforces an immediate update.
  Future<void> checkForForceUpdate() async {
    if (kIsWeb || !Platform.isAndroid || _checkInFlight) return;
    _checkInFlight = true;
    state = state.copyWith(isChecking: true, clearError: true);

    try {
      final info = await InAppUpdate.checkForUpdate();
      AppLogger.debug(
        'Play In-App Update: availability=${info.updateAvailability}, '
        'immediateAllowed=${info.immediateUpdateAllowed}, '
        'versionCode=${info.availableVersionCode}',
      );

      if (info.updateAvailability == UpdateAvailability.updateAvailable) {
        state = state.copyWith(
          isUpdateRequired: true,
          isChecking: false,
          availableVersionCode: info.availableVersionCode,
        );
        await _triggerImmediateUpdate(info);
      } else if (info.updateAvailability ==
          UpdateAvailability.developerTriggeredUpdateInProgress) {
        state = state.copyWith(
          isUpdateRequired: true,
          isChecking: false,
          availableVersionCode: info.availableVersionCode,
        );
        await _triggerImmediateUpdate(info);
      } else {
        state = state.copyWith(
          isUpdateRequired: false,
          isChecking: false,
          clearError: true,
        );
      }
    } on PlatformException catch (e) {
      // Expected on debug / sideloaded APKs not installed via Google Play.
      AppLogger.debug('In-App Update skipped (${e.code}): ${e.message}');
      state = state.copyWith(isChecking: false);
    } catch (e) {
      AppLogger.debug('In-App Update check error: $e');
      state = state.copyWith(isChecking: false);
    } finally {
      _checkInFlight = false;
    }
  }

  Future<void> _triggerImmediateUpdate(AppUpdateInfo info) async {
    if (!info.immediateUpdateAllowed) {
      state = state.copyWith(
        isUpdating: false,
        errorMessage: 'Please update Milanzo from Google Play Store to continue.',
      );
      return;
    }

    state = state.copyWith(isUpdating: true, clearError: true);
    try {
      final result = await InAppUpdate.performImmediateUpdate();
      if (result == AppUpdateResult.success) {
        state = state.copyWith(
          isUpdateRequired: false,
          isUpdating: false,
          clearError: true,
        );
      } else if (result == AppUpdateResult.userDeniedUpdate) {
        state = state.copyWith(
          isUpdateRequired: true,
          isUpdating: false,
          errorMessage:
              'Update is mandatory to continue using Milanzo. Please update now.',
        );
      } else {
        state = state.copyWith(
          isUpdateRequired: true,
          isUpdating: false,
          errorMessage:
              'Unable to complete update automatically. Please try again.',
        );
      }
    } catch (e) {
      AppLogger.error('performImmediateUpdate failed', e);
      state = state.copyWith(
        isUpdateRequired: true,
        isUpdating: false,
        errorMessage:
            'Could not launch Play Store update. Please update from Google Play.',
      );
    }
  }

  /// Retries the Google Play immediate update flow.
  Future<void> retryUpdate() => checkForForceUpdate();
}

final inAppUpdateProvider =
    NotifierProvider<InAppUpdateNotifier, InAppUpdateState>(
  InAppUpdateNotifier.new,
);
