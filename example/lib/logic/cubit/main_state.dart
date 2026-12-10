part of "main_cubit.dart";

class MainState extends Equatable {
  final String loadingId;

  /// Null until the stored session is checked.
  final bool? authenticated;

  /// The last session ended without the user signing out.
  final bool sessionExpired;

  const MainState({this.loadingId = "", this.authenticated, this.sessionExpired = false});

  MainState copyWith({String? loadingId, bool? authenticated, bool? sessionExpired}) {
    return MainState(
      loadingId: loadingId ?? this.loadingId,
      authenticated: authenticated ?? this.authenticated,
      sessionExpired: sessionExpired ?? this.sessionExpired,
    );
  }

  @override
  List<Object?> get props => [loadingId, authenticated, sessionExpired];
}
