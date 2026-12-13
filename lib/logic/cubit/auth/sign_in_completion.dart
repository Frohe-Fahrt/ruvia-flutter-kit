import "package:bloc/bloc.dart";
import "package:ruvia_kit/logic/cubit/ruvia_main_cubit.dart";
import "package:ruvia_kit/logic/exceptions.dart";

/// What every way of signing in does once its session has started: load who signed in
/// into the `ViewerCubit` and mark the app signed in.
mixin SignInCompletion<S> on Cubit<S> {
  RuviaMainCubit get mainCubit;

  /// Loads the viewer, then marks the app signed in, even when the viewer could not be
  /// loaded.
  Future<void> completeSignIn() async {
    await _loadViewer();
    await mainCubit.updateAuthenticated(value: true);
  }

  // The session has started, so the user is signed in even when who they are cannot
  // be loaded yet: without a network the app loads the viewer later.
  Future<void> _loadViewer() async {
    try {
      final viewer = await mainCubit.viewerRepo.me();
      mainCubit.viewerCubit.updateViewer(viewer: viewer);
    } on NetworkError {
      return;
    } catch (error, stacktrace) {
      // ignore: invalid_use_of_protected_member
      Bloc.observer.onError(this, error, stacktrace);
    }
  }
}
