/// Uniform failure types for the whole app.
///
/// Implemented as a native Dart 3 `sealed` class (no codegen) so exhaustive
/// `switch` handling is compiler-enforced in the presentation layer.
library;

sealed class Failure {
  const Failure(this.message);

  /// Human-readable message safe to surface in the UI.
  final String message;

  @override
  String toString() => '$runtimeType($message)';
}

/// A Postgrest / database error (constraint violation, RLS denial, etc.).
class ServerFailure extends Failure {
  const ServerFailure(super.message, {this.code});
  final String? code;
}

/// An authentication / authorization error.
class AuthFailure extends Failure {
  const AuthFailure(super.message);
}

/// No / lost network connectivity.
class NetworkFailure extends Failure {
  const NetworkFailure([super.message = 'No internet connection.']);
}

/// A client-side validation error before a request is even sent.
class ValidationFailure extends Failure {
  const ValidationFailure(super.message);
}

/// Anything uncategorized.
class UnknownFailure extends Failure {
  const UnknownFailure([super.message = 'Something went wrong.']);
}
