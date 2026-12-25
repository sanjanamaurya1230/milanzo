import 'package:date_your_love/core/network/api_endpoints.dart';
import 'package:date_your_love/services/service_locator.dart';
import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';

/// Tracks global server maintenance state (e.g., HTTP 503 Service Unavailable).
class MaintenanceService {
  MaintenanceService._();
  static final MaintenanceService instance = MaintenanceService._();

  final ValueNotifier<bool> isUnderMaintenance = ValueNotifier<bool>(false);
  final ValueNotifier<bool> isChecking = ValueNotifier<bool>(false);

  static bool isMaintenanceResponse(int? statusCode, dynamic data) {
    if (statusCode == 503) return true;
    if (data is String) {
      final lower = data.toLowerCase();
      if (lower.contains('503 service unavailable') ||
          lower.contains('maintenance downtime')) {
        return true;
      }
    }
    return false;
  }

  void triggerMaintenance() {
    if (!isUnderMaintenance.value) {
      isUnderMaintenance.value = true;
    }
  }

  void clearMaintenance() {
    if (isUnderMaintenance.value) {
      isUnderMaintenance.value = false;
    }
  }

  Future<bool> retryNow() async {
    if (isChecking.value) return false;
    isChecking.value = true;
    try {
      final dio = sl<Dio>();
      final response = await dio.get(ApiEndpoints.configApiEndPoint);
      final ok =
          response.statusCode != null &&
          response.statusCode! < 500 &&
          !isMaintenanceResponse(response.statusCode, response.data);
      if (ok) {
        clearMaintenance();
        return true;
      }
      return false;
    } on DioException catch (e) {
      if (e.response != null &&
          !isMaintenanceResponse(e.response?.statusCode, e.response?.data)) {
        // Server responded with a non-503 status (back online).
        clearMaintenance();
        return true;
      }
      return false;
    } catch (_) {
      return false;
    } finally {
      isChecking.value = false;
    }
  }
}
