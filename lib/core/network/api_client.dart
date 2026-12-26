import 'package:date_your_love/core/errors/app_exception.dart';
import 'package:dio/dio.dart';

class ApiClient {
  final Dio _dio;
  String? _authToken;

  ApiClient(this._dio);

  String? get authToken => _authToken;

  void setAuthToken(String token) {
    _authToken = token;
  }
  void clearAuthToken() {
    _authToken = null;
  }

  Options _mergeOptions(
      Options? options, {
        dynamic data,
        bool isFormData = false,
      }) {
    final headers = <String, dynamic>{};

    if (_authToken != null && _authToken!.isNotEmpty) {
      headers['Authorization'] = 'Bearer $_authToken';
    }

    final useFormData = isFormData || data is FormData;

    if (useFormData) {
      return (options ?? Options()).copyWith(
        headers: {
          ...headers,
          'Accept': 'application/json',
        },
        contentType: Headers.multipartFormDataContentType,
      );
    }

    return (options ?? Options()).copyWith(
      headers: {
        ...headers,
        'Accept': 'application/json',
      },
      contentType: Headers.jsonContentType,
    );
  }

  Future<Response> get(
      String path, {
        Map<String, dynamic>? queryParameters,
        Options? options,
        CancelToken? cancelToken,
      }) async {
    try {
      final response = await _dio.get(
        path,
        queryParameters: queryParameters,
        options: _mergeOptions(options),
        cancelToken: cancelToken,
      );
      return _handleResponse(response);
    } on DioException catch (e) {
      throw _handleDioError(e);
    }
  }

  Future<Response> post(
      String path, {
        dynamic data,
        Map<String, dynamic>? queryParameters,
        Options? options,
        CancelToken? cancelToken,
        bool isFormData = false,
      }) async {
    try {
      final response = await _dio.post(
        path,
        data: data,
        queryParameters: queryParameters,
        options: _mergeOptions(options, data: data, isFormData: isFormData),
        cancelToken: cancelToken,
      );
      return _handleResponse(response);
    } on DioException catch (e) {
      throw _handleDioError(e);
    }
  }

  Future<Response> put(
      String path, {
        dynamic data,
        Map<String, dynamic>? queryParameters,
        Options? options,
        CancelToken? cancelToken,
        bool isFormData = false,
      }) async {
    try {
      final response = await _dio.put(
        path,
        data: data,
        queryParameters: queryParameters,
        options: _mergeOptions(options, data: data, isFormData: isFormData),
        cancelToken: cancelToken,
      );
      return _handleResponse(response);
    } on DioException catch (e) {
      throw _handleDioError(e);
    }
  }

  Future<Response> patch(
      String path, {
        dynamic data,
        Map<String, dynamic>? queryParameters,
        Options? options,
        CancelToken? cancelToken,
        bool isFormData = false,
      }) async {
    try {
      final response = await _dio.patch(
        path,
        data: data,
        queryParameters: queryParameters,
        options: _mergeOptions(options, data: data, isFormData: isFormData),
        cancelToken: cancelToken,
      );
      return _handleResponse(response);
    } on DioException catch (e) {
      throw _handleDioError(e);
    }
  }

  Future<Response> delete(
      String path, {
        dynamic data,
        Map<String, dynamic>? queryParameters,
        Options? options,
        CancelToken? cancelToken,
        bool isFormData = false,
      }) async {
    try {
      final response = await _dio.delete(
        path,
        data: data,
        queryParameters: queryParameters,
        options: _mergeOptions(options, data: data, isFormData: isFormData),
        cancelToken: cancelToken,
      );
      return _handleResponse(response);
    } on DioException catch (e) {
      throw _handleDioError(e);
    }
  }

  Response _handleResponse(Response response) {
    final code = response.statusCode;
    final body = response.data;

    if (code == null) {
      throw AppException('Unknown Error', null, body);
    }

    switch (code) {
      case 200:
      case 201:
      case 202:
      case 204:
        return response;

      case 400:
        throw BadRequestException(
          body is Map ? (body['message'] ?? 'Bad Request') : 'Bad Request',
          code,
          body,
        );

      case 401:
        throw UnauthorizedException(
          body is Map ? (body['message'] ?? 'Unauthorized') : 'Unauthorized',
          code,
          body,
        );

      case 403:
        throw ForbiddenException(
          body is Map ? (body['message'] ?? 'Access Denied') : 'Access Denied',
          code,
          body,
        );

      case 404:
        throw NotFoundException(
          body is Map ? (body['message'] ?? 'Data Not Found') : 'Data Not Found',
          code,
          body,
        );

      case 409:
        throw ConflictException(
          body is Map ? (body['message'] ?? 'Conflict Error') : 'Conflict Error',
          code,
          body,
        );

      case 413:
        throw AppException(
          body is Map ? (body['message'] ?? 'Payload Too Large') : 'Payload Too Large',
          code,
          body,
        );

      case 422:
        throw ValidationException(
          body is Map ? (body['message'] ?? 'Validation Failed') : 'Validation Failed',
          code,
          body,
        );

      case 429:
        throw AppException('Too Many Requests', code, body);

      case 500:
        throw ServerException(
          body is Map ? (body['message'] ?? 'Internal Server Error') : 'Internal Server Error',
          code,
          body,
        );

      case 502:
        throw ServerException('Bad Gateway', code, body);

      case 503:
        throw ServerException('Service Unavailable', code, body);

      case 504:
        throw ServerException('Gateway Timeout', code, body);

      default:
        throw AppException(
          body is Map ? (body['message'] ?? 'Something Went Wrong') : 'Something Went Wrong',
          code,
          body,
        );
    }
  }

  AppException _handleDioError(DioException e) {
    if (e.type == DioExceptionType.connectionTimeout ||
        e.type == DioExceptionType.receiveTimeout ||
        e.type == DioExceptionType.sendTimeout) {
      return NetworkException('Connection Timeout');
    } else if (e.type == DioExceptionType.connectionError) {
      return NetworkException('No Internet Connection');
    }

    if (e.response != null) {
      try {
        return _handleResponseAsException(e.response!);
      } catch (err) {
        if (err is AppException) return err;
        return AppException(err.toString());
      }
    }
    return AppException('Network Error: ${e.message}');
  }

  AppException _handleResponseAsException(Response response) {
    final statusCode = response.statusCode;
    final body = response.data;
    final message = body is Map ? (body['message'] ?? 'Something went wrong') : 'Something went wrong';

    if (statusCode == 401) {
      return UnauthorizedException(message, statusCode, body);
    } else if (statusCode == 403) {
      return ForbiddenException(message, statusCode, body);
    } else if (statusCode == 500) {
      return ServerException(message, statusCode, body);
    } else {
      return AppException(message, statusCode, body);
    }
  }
}