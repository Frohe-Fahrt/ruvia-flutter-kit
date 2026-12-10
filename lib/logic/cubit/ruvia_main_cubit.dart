import "package:ruvia_kit/logic/cubit/viewer_cubit.dart";
import "package:ruvia_kit/logic/repos/auth_repo.dart";
import "package:ruvia_kit/logic/repos/viewer_repo.dart";

/// The part of an app's `MainCubit` that the kit's cubits use. Each app's `MainCubit`
/// implements it and holds the kit's repos and core cubit next to its own, so the
/// kit's screen cubits take `mainCubit` and nothing else, like the app's own.
abstract interface class RuviaMainCubit {
  AuthRepo get authRepo;
  ViewerRepo get viewerRepo;
  ViewerCubit get viewerCubit;

  /// Marks the app signed in or out; the app's router follows.
  Future<void> updateAuthenticated({required bool value});
}
