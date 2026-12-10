import "dart:async";

import "package:bloc/bloc.dart";
import "package:equatable/equatable.dart";
import "package:ruvia_kit/ruvia_kit.dart";

part "main_state.dart";

/// Holds the repos and core cubits, and whether the app is signed in. The kit's
/// sign-in cubits reach it as [RuviaMainCubit].
class MainCubit extends Cubit<MainState> implements RuviaMainCubit {
  @override
  final AuthRepo authRepo;
  @override
  final ViewerRepo viewerRepo;
  @override
  final ViewerCubit viewerCubit;
  late final StreamSubscription<Session?> _sessionSubscription;

  MainCubit({required this.authRepo, required this.viewerRepo, required this.viewerCubit}) : super(const MainState()) {
    _sessionSubscription = authRepo.graphqlService.sessionChanges.listen(_onSessionChanged);
  }

  /// Looks for a stored session and, when there is one, loads who it belongs to.
  Future<void> appStarted() async {
    try {
      final session = await authRepo.graphqlService.restoreSession();
      emit(state.copyWith(authenticated: session != null));
    } catch (error, stacktrace) {
      emit(state.copyWith(authenticated: false));
      // ignore: invalid_use_of_protected_member
      Bloc.observer.onError(this, error, stacktrace);
    }

    if (state.authenticated == true) await loadViewer();
  }

  /// Loads who is signed in into the [viewerCubit].
  Future<void> loadViewer() async {
    try {
      final viewer = await viewerRepo.me();
      viewerCubit.updateViewer(viewer: viewer);
    } on SessionExpiredError {
      // The service ended the session, and [_onSessionChanged] signed out.
      return;
    } on UnauthenticatedError {
      // The user may no longer use this app, though the session was refreshed.
      await authRepo.graphqlService.endSession();
    } on NetworkError {
      // Signed in without a network: who it is shows once the app is back online.
      return;
    } catch (error, stacktrace) {
      // ignore: invalid_use_of_protected_member
      Bloc.observer.onError(this, error, stacktrace);
    }
  }

  @override
  Future<void> updateAuthenticated({required bool value}) async {
    emit(state.copyWith(authenticated: value, sessionExpired: false));
  }

  /// Signs out on the server, when it answers, and here in any case.
  Future<void> logout() async {
    emit(state.copyWith(loadingId: "loggingOut"));
    try {
      await authRepo.signOut();
    } on RuviaApiError {
      // The server may be out of reach or the session over already: the session
      // ends on this device either way.
    }

    viewerCubit.clearViewer();
    emit(state.copyWith(loadingId: "", authenticated: false, sessionExpired: false));
    try {
      await authRepo.graphqlService.endSession();
    } catch (error, stacktrace) {
      // ignore: invalid_use_of_protected_member
      Bloc.observer.onError(this, error, stacktrace);
    }
  }

  // A session that ends while signed in, without [logout], ran out or was revoked.
  void _onSessionChanged(Session? session) {
    if (session != null || state.authenticated != true) return;
    viewerCubit.clearViewer();
    emit(state.copyWith(authenticated: false, sessionExpired: true));
  }

  @override
  Future<void> close() {
    _sessionSubscription.cancel();
    return super.close();
  }
}
