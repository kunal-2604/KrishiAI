abstract class AppException implements Exception {
  final String message;
  final String? code;

  AppException(this.message, {this.code});

  @override
  String toString() => message;
}

class NetworkException extends AppException {
  NetworkException([super.message = 'No internet connection or network timeout. Please check your signal.'])
      : super(code: 'NETWORK_ERROR');
}

class ServerException extends AppException {
  final int? statusCode;
  ServerException([super.message = 'Server error occurred. Please try again later.', this.statusCode])
      : super(code: 'SERVER_ERROR');
}

class AuthException extends AppException {
  AuthException([super.message = 'Authentication failed. Please log in again.'])
      : super(code: 'AUTH_ERROR');
}

class ValidationException extends AppException {
  ValidationException([super.message = 'Invalid data provided.'])
      : super(code: 'VALIDATION_ERROR');
}
