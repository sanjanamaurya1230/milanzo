import 'package:date_your_love/core/errors/app_exception.dart';
import 'package:date_your_love/core/utils/logger.dart';
import 'package:dio/dio.dart';

class ErrorHandler {
  static AppException handle(dynamic error) {
    if (error is DioException) {
      return _handleDioError(error);
    } else if (error is AppException) {
      return error;
    } else {
      AppLogger.error("Unexpected Error", error);
      return AppException(error.toString());
    }
  }

  static AppException _handleDioError(DioException error) {
    switch (error.type) {
      case DioExceptionType.connectionTimeout:
      case DioExceptionType.sendTimeout:
      case DioExceptionType.receiveTimeout:
        return NetworkException("Connection timed out");
      case DioExceptionType.badResponse:
        final statusCode = error.response?.statusCode;
        final body = error.response?.data;
        final message = body is Map ? (body['message'] ?? "Server error") : "Server error";
        return AppException(message, statusCode, body);
      case DioExceptionType.cancel:
        return AppException("Request cancelled");
      case DioExceptionType.connectionError:
        return NetworkException("No internet connection");
      default:
        return AppException("Something went wrong");
    }
  }
}
