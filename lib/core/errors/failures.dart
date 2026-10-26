sealed class Failure {
  const Failure({required this.message, this.code, this.statusCode});

  final String message;
  final String? code;
  final int? statusCode;

  @override
  String toString() =>
      '$runtimeType(message: $message, code: $code, statusCode: $statusCode)';
}

class ServerFailure extends Failure {
  const ServerFailure({required super.message, super.code, super.statusCode});
}

class NetworkFailure extends Failure {
  const NetworkFailure({
    super.message = 'No internet connection. Please check your network.',
    super.code = 'NETWORK_ERROR',
    super.statusCode,
  });
}

class UnauthorizedFailure extends Failure {
  const UnauthorizedFailure({
    super.message = 'Session expired. Please log in again.',
    super.code = 'UNAUTHORIZED',
    super.statusCode = 401,
  });
}

class ValidationFailure extends Failure {
  const ValidationFailure({
    required super.message,
    super.code,
    super.statusCode = 400,
    this.fieldErrors = const {},
  });

  final Map<String, String> fieldErrors;
}

class NotFoundFailure extends Failure {
  const NotFoundFailure({
    required super.message,
    super.code,
    super.statusCode = 404,
  });
}

class AccountRestrictedFailure extends Failure {
  const AccountRestrictedFailure({
    required super.message,
    super.code = 'ACCOUNT_RESTRICTED',
    super.statusCode = 403,
  });
}
