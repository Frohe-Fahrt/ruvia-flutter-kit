/// What went wrong in the sign-in flow, for the screen to put into words under the
/// field.
enum SignInErrorType {
  /// The API refused the email address.
  invalidEmail,

  /// The code is wrong, used or expired, or the email may not sign in here.
  invalidCode,

  /// Too many codes were asked for; the state's `retryAfter` says how long to wait.
  tooManyRequests,

  /// The API could not send the email with the code.
  emailNotSent,

  /// The request got no answer.
  noConnection,

  /// The session ended without the user signing out.
  sessionExpired,
}
