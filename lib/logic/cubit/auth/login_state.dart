part of "login_cubit.dart";

class LoginState extends Equatable {
  final String loadingId;

  /// The email the last code was sent to.
  final String email;

  /// Until when the last code sent is valid.
  final DateTime? codeExpiresAt;
  final SignInErrorType? errorType;

  /// Seconds until a new code can be asked for, with [SignInErrorType.tooManyRequests].
  final int? retryAfter;

  const LoginState({this.loadingId = "", this.email = "", this.codeExpiresAt, this.errorType, this.retryAfter});

  LoginState copyWith({String? loadingId, String? email, DateTime? codeExpiresAt, SignInErrorType? errorType, bool clearErrorType = false, int? retryAfter}) {
    return LoginState(
      loadingId: loadingId ?? this.loadingId,
      email: email ?? this.email,
      codeExpiresAt: codeExpiresAt ?? this.codeExpiresAt,
      errorType: clearErrorType ? null : (errorType ?? this.errorType),
      retryAfter: clearErrorType ? null : (retryAfter ?? this.retryAfter),
    );
  }

  @override
  List<Object?> get props => [loadingId, email, codeExpiresAt, errorType, retryAfter];
}
