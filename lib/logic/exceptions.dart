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

/// The username or the password is wrong, or the user may not sign in to this API with
/// a password. The API gives the same answer for a username it does not know.
class InvalidCredentialsError extends RuviaApiError {
  const InvalidCredentialsError(super.message);
}

/// Too many sign-in codes were asked for, or too many wrong passwords were given for a
/// username; a new code or another password can be tried in [retryAfter] seconds.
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

/// A place lies outside the area the API serves, such as a point on the map with no
/// address near it.
class OutsideAreaError extends RuviaApiError {
  const OutsideAreaError(super.message);
}

/// A service the API depends on, such as the address search or the routing, did not
/// answer; trying again later may work.
class ServiceUnavailableError extends RuviaApiError {
  const ServiceUnavailableError(super.message);
}

/// No vehicle can take the trip asked for at that time.
class NoOfferError extends RuviaApiError {
  const NoOfferError(super.message);
}

/// The user's profile lacks what the request needs, such as the name and phone number
/// a booking needs.
class ProfileIncompleteError extends RuviaApiError {
  const ProfileIncompleteError(super.message);
}

/// The booking can no longer be cancelled, as the passenger has been picked up.
class BookingNotCancellableError extends RuviaApiError {
  const BookingNotCancellableError(super.message);
}

/// The booking can no longer be changed, as it is cancelled, driven, or its passengers
/// are on board.
class BookingNotChangeableError extends RuviaApiError {
  const BookingNotChangeableError(super.message);
}

/// The shift picked cannot take the ride: it belongs to another service, is blocked,
/// ended, or already drives the ride.
class ShiftNotAssignableError extends RuviaApiError {
  const ShiftNotAssignableError(super.message);
}

/// The shift picked has no room for the ride, not even up to two hours later.
class NoRoomInShiftError extends RuviaApiError {
  const NoRoomInShiftError(super.message);
}

/// No shift runs right now: a message to every running shift would reach nobody.
class NoShiftRunningError extends RuviaApiError {
  const NoShiftRunningError(super.message);
}

/// The ride fits the shift picked only [delayMinutes] later than booked; with a reason
/// the control centre assigns it anyway.
class RideLateError extends RuviaApiError {
  final int delayMinutes;

  const RideLateError(super.message, {required this.delayMinutes});
}

/// The passenger has not accepted the current conditions of carriage or privacy notice,
/// which a booking in the passenger app needs.
class LegalTextsNotAcceptedError extends RuviaApiError {
  const LegalTextsNotAcceptedError(super.message);
}

/// A legal text to accept is no longer the current version: a new one came out meanwhile.
class LegalTextOutdatedError extends RuviaApiError {
  const LegalTextOutdatedError(super.message);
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
