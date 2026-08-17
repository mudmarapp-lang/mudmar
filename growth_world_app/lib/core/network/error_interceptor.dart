import 'package:dio/dio.dart';
import '../error/exceptions.dart';

class ErrorInterceptor extends Interceptor {
  @override
  void onError(DioException err, ErrorInterceptorHandler handler) {
    if (err.response != null) {
      final statusCode = err.response!.statusCode;
      final data = err.response!.data;
      
      String message = 'An unexpected error occurred';
      String? code;

      if (data is Map<String, dynamic> && data['error'] != null) {
        message = data['error']['message'] ?? message;
        code = data['error']['code'];
      } else if (data is Map<String, dynamic> && data['message'] != null) {
        message = data['message'];
      }

      AppException appException;
      switch (statusCode) {
        case 400:
          appException = ValidationException(message, code);
          break;
        case 401:
          appException = UnauthorizedException(message, code);
          break;
        case 403:
          appException = ForbiddenException(message, code);
          break;
        case 404:
          appException = NotFoundException(message, code);
          break;
        case 409:
          appException = ConflictException(message, code);
          break;
        case 500:
        default:
          appException = ServerException(message, code);
          break;
      }
      return handler.next(err.copyWith(error: appException));
    } else {
      return handler.next(err.copyWith(error: ServerException('Network error: Please check your connection')));
    }
  }
}
