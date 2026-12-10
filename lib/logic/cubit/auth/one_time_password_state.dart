part of "one_time_password_cubit.dart";

class OneTimePasswordState extends Equatable {
  final String loadingId;

  /// The email the code was sent to.
  final String email;

  /// Until when the code sent last is valid.
  final DateTime? codeExpiresAt;
  final bool codeResent;
  final SignInErrorType? errorType;

  /// Seconds until a new code can be asked for, with [SignInErrorType.tooManyRequests].
  final int? retryAfter;

  const OneTimePasswordState({this.loadingId = "", this.email = "", this.codeExpiresAt, this.codeResent = false, this.errorType, this.retryAfter});

  OneTimePasswordState copyWith({
    String? loadingId,
    String? email,
    DateTime? codeExpiresAt,
    bool? codeResent,
    SignInErrorType? errorType,
    bool clearErrorType = false,
    int? retryAfter,
  }) {
    return OneTimePasswordState(
      loadingId: loadingId ?? this.loadingId,
      email: email ?? this.email,
      codeExpiresAt: codeExpiresAt ?? this.codeExpiresAt,
      codeResent: codeResent ?? this.codeResent,
      errorType: clearErrorType ? null : (errorType ?? this.errorType),
      retryAfter: clearErrorType ? null : (retryAfter ?? this.retryAfter),
    );
  }

  @override
  List<Object?> get props => [loadingId, email, codeExpiresAt, codeResent, errorType, retryAfter];
}
