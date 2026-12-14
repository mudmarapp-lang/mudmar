class AppException implements Exception {
  final String message;
  final String? code;
  AppException(this.message, [this.code]);

  @override
  String toString() => message;
}

class ValidationException extends AppException {
  ValidationException(super.message, [super.code]);
}

class UnauthorizedException extends AppException {
  UnauthorizedException(super.message, [super.code]);
}

class ForbiddenException extends AppException {
  ForbiddenException(super.message, [super.code]);
}

class NotFoundException extends AppException {
  NotFoundException(super.message, [super.code]);
}

class ConflictException extends AppException {
  ConflictException(super.message, [super.code]);
}

class ServerException extends AppException {
  ServerException(super.message, [super.code]);
}
