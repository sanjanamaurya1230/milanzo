class AppException implements Exception {
  final String message;
  final int? statusCode;
  final dynamic data;

  AppException(this.message, [this.statusCode, this.data]);

  @override
  String toString() => message;
}

class NetworkException extends AppException {
  NetworkException(super.message, [super.statusCode, super.data]);
}

class ValidationException extends AppException {
  ValidationException(super.message, [super.statusCode, super.data]);
}

class UnauthorizedException extends AppException {
  UnauthorizedException(super.message, [super.statusCode, super.data]);
}

class ForbiddenException extends AppException {
  ForbiddenException(super.message, [super.statusCode, super.data]);
}

class NotFoundException extends AppException {
  NotFoundException(super.message, [super.statusCode, super.data]);
}

class BadRequestException extends AppException {
  BadRequestException(super.message, [super.statusCode, super.data]);
}

class ConflictException extends AppException {
  ConflictException(super.message, [super.statusCode, super.data]);
}

class ServerException extends AppException {
  ServerException(super.message, [super.statusCode, super.data]);
}
