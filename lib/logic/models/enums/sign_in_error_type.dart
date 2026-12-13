import "package:flutter/widgets.dart";
import "package:ruvia_kit/l10n/ruvia_kit_localizations.dart";

/// What went wrong in a sign-in step, for the screen to show under the field.
enum SignInErrorType {
  /// The API refused the email address.
  invalidEmail,

  /// The code is wrong, used or expired, or the email may not sign in here.
  invalidCode,

  /// Too many codes were asked for; the state's `retryAfter` says how long to wait.
  tooManyRequests,

  /// The username or the password is wrong.
  invalidCredentials,

  /// Too many wrong passwords locked the username; the state's `retryAfter` says how
  /// long.
  passwordLocked,

  /// The API could not send the email with the code.
  emailNotSent,

  /// The request got no answer.
  noConnection;

  /// The message under the field; [retryAfter] is in seconds, for [tooManyRequests] and
  /// [passwordLocked].
  String getMessage(BuildContext context, {int? retryAfter}) {
    final l10n = RuviaKitLocalizations.of(context)!;

    return switch (this) {
      invalidEmail => l10n.signInInvalidEmail,
      invalidCode => l10n.signInInvalidCode,
      tooManyRequests => l10n.signInTooManyRequests(((retryAfter ?? 60) / 60).ceil().clamp(1, 60)),
      invalidCredentials => l10n.signInInvalidCredentials,
      passwordLocked => _lockedMessage(l10n, retryAfter ?? 60),
      emailNotSent => l10n.signInEmailNotSent,
      noConnection => l10n.signInNoConnection,
    };
  }

  // Up to an hour the wait is said in minutes, beyond in hours, each rounded up so the
  // wait is never shorter than said.
  static String _lockedMessage(RuviaKitLocalizations l10n, int retryAfter) {
    final minutes = (retryAfter / 60).ceil().clamp(1, 24 * 60);
    return minutes <= 60 ? l10n.signInPasswordLockedMinutes(minutes) : l10n.signInPasswordLockedHours((minutes / 60).ceil());
  }
}
