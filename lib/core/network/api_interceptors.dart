import 'package:date_your_love/core/network/account_block_service.dart';
import 'package:date_your_love/core/network/api_endpoints.dart';
import 'package:date_your_love/core/network/maintenance_service.dart';
import 'package:date_your_love/core/storage/local_storage.dart';
import 'package:date_your_love/core/utils/logger.dart';
import 'package:dio/dio.dart';

class ApiInterceptor extends Interceptor {
  @override
  void onRequest(RequestOptions options, RequestInterceptorHandler handler) {
    final userId = LocalStorage.getUserId();
    if (userId != null) {
      options.headers['user-id'] = userId;
    }

    final token = LocalStorage.getAuthToken();
    if (token != null && token.isNotEmpty) {
      options.headers['Authorization'] = 'Bearer $token';
    }

    AppLogger.debug('REQUEST[${options.method}] => PATH: ${options.path}');
    AppLogger.debug('Headers: ${options.headers}');
    final data = options.data;
    if (data is FormData) {
      AppLogger.debug('Body (form-data fields):');
      for (final field in data.fields) {
        AppLogger.debug('  ${field.key} = ${field.value}');
      }
      AppLogger.debug('Body (form-data files):');
      for (final file in data.files) {
        AppLogger.debug('  ${file.key} = ${file.value.filename} '
            '(${file.value.length} bytes)');
      }
    } else if (data != null) {
      AppLogger.debug('Body: $data');
    }

    super.onRequest(options, handler);
  }

  @override
  void onResponse(Response response, ResponseInterceptorHandler handler) {
    AppLogger.debug('RESPONSE[${response.statusCode}] => PATH: ${response.requestOptions.path}');
    AppLogger.debug('RESPONSE BODY: ${response.data}');
    if (MaintenanceService.isMaintenanceResponse(
      response.statusCode,
      response.data,
    )) {
      MaintenanceService.instance.triggerMaintenance();
    } else if (response.statusCode != null && response.statusCode! < 500) {
      MaintenanceService.instance.clearMaintenance();
    }
    super.onResponse(response, handler);
  }

  @override
  void onError(DioException err, ErrorInterceptorHandler handler) {
    AppLogger.error(
      'ERROR[${err.response?.statusCode}] => PATH: ${err.requestOptions.path}',
      err.message,
    );
    if (err.response?.data != null) {
      AppLogger.error('ERROR RESPONSE BODY: ${err.response?.data}');
    }
    if (MaintenanceService.isMaintenanceResponse(
      err.response?.statusCode,
      err.response?.data,
    )) {
      MaintenanceService.instance.triggerMaintenance();
    } else if (AccountBlockService.isBlockedApiError(
      err.response?.statusCode,
      err.response?.data,
    )) {
      final path = err.requestOptions.path;
      final isAuthPublicEndpoint =
          path.contains(ApiEndpoints.sendOtpApiEndPoint) ||
          path.contains(ApiEndpoints.verifyOtpApiEndPoint);
      if (!isAuthPublicEndpoint) {
        AccountBlockService.instance.triggerForceLogout(
          payload: err.response?.data,
        );
      }
    }
    super.onError(err, handler);
  }
}