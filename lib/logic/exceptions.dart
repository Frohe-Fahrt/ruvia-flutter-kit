/// An error the RUVIA API answered with, by its `extensions.errorCode`, or a request
/// that got no answer at all.
///
/// `GraphqlService` throws these and nothing else maps API errors: repos rethrow,
/// cubits catch the ones they expect.
sealed class RuviaApiError implements Exception {
  final String message;

  const RuviaApiError(this.message);

  @override
  String toString() => "$runtimeType: $message";
}

/// The sign-in code is wrong, used, expired or out of attempts, or the email may not
/// sign in to this API.
class InvalidSignInCodeError extends RuviaApiError {
  const InvalidSignInCodeError(super.message);
}

/// Too many sign-in codes were asked for; a new one can be asked for in [retryAfter]
/// seconds.
class TooManyRequestsError extends RuviaApiError {
  final int retryAfter;

  const TooManyRequestsError(super.message, {required this.retryAfter});
}

/// The refresh token is unknown, used, signed out or expired.
class InvalidRefreshTokenError extends RuviaApiError {
  const InvalidRefreshTokenError(super.message);
}

/// The request needs a signed-in session and has none that is valid.
class UnauthenticatedError extends RuviaApiError {
  const UnauthenticatedError(super.message);
}

/// The signed-in user may not do [action].
class ForbiddenError extends RuviaApiError {
  final String? action;

  const ForbiddenError(super.message, {this.action});
}

/// The record does not exist, or the signed-in user may not see it.
class NotFoundError extends RuviaApiError {
  final String? resourceType;
  final String? resourceId;

  const NotFoundError(super.message, {this.resourceType, this.resourceId});
}

/// An input [field] is invalid, for the [reasons] given.
class ValidationError extends RuviaApiError {
  final String field;
  final List<String> reasons;

  const ValidationError(super.message, {required this.field, this.reasons = const []});
}

/// The API could not send an email.
class EmailDeliveryError extends RuviaApiError {
  const EmailDeliveryError(super.message);
}

/// The API failed for a reason it does not tell, or answered with an error code the
/// kit does not know.
class UnhandledError extends RuviaApiError {
  final String? errorCode;

  const UnhandledError(super.message, {this.errorCode});
}

/// The request got no answer: no network, a timeout, or a response that was not
/// GraphQL.
class NetworkError extends RuviaApiError {
  const NetworkError(super.message);
}

/// The session ended because the API refused to refresh it; the user signs in again.
class SessionExpiredError extends RuviaApiError {
  const SessionExpiredError(super.message);
}
