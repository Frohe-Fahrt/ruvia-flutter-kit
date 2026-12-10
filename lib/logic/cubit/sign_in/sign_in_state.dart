part of "sign_in_cubit.dart";

class SignInState extends Equatable {
  final String loadingId;

  /// Whether the stored session has been looked for; until then the app cannot tell
  /// whether someone is signed in.
  final bool sessionChecked;
  final bool signedIn;

  /// The email the code was sent to.
  final String email;

  /// Until when the code sent last is valid; set while the code is being entered.
  final DateTime? codeExpiresAt;
  final bool codeResent;
  final User? user;
  final SignInErrorType? errorType;

  /// Seconds until a new code can be asked for, with [SignInErrorType.tooManyRequests].
  final int? retryAfter;

  const SignInState({
    this.loadingId = "",
    this.sessionChecked = false,
    this.signedIn = false,
    this.email = "",
    this.codeExpiresAt,
    this.codeResent = false,
    this.user,
    this.errorType,
    this.retryAfter,
  });

  SignInState copyWith({
    String? loadingId,
    bool? sessionChecked,
    bool? signedIn,
    String? email,
    DateTime? codeExpiresAt,
    bool clearCodeExpiresAt = false,
    bool? codeResent,
    User? user,
    SignInErrorType? errorType,
    bool clearErrorType = false,
    int? retryAfter,
  }) {
    return SignInState(
      loadingId: loadingId ?? this.loadingId,
      sessionChecked: sessionChecked ?? this.sessionChecked,
      signedIn: signedIn ?? this.signedIn,
      email: email ?? this.email,
      codeExpiresAt: clearCodeExpiresAt ? null : (codeExpiresAt ?? this.codeExpiresAt),
      codeResent: codeResent ?? this.codeResent,
      user: user ?? this.user,
      errorType: clearErrorType ? null : (errorType ?? this.errorType),
      retryAfter: clearErrorType ? null : (retryAfter ?? this.retryAfter),
    );
  }

  @override
  List<Object?> get props => [loadingId, sessionChecked, signedIn, email, codeExpiresAt, codeResent, user, errorType, retryAfter];
}
