import "package:bloc/bloc.dart";

/// Collects the errors cubits forward to `Bloc.observer`.
class RecordingBlocObserver extends BlocObserver {
  final List<Object> errors = [];

  @override
  void onError(BlocBase bloc, Object error, StackTrace stackTrace) {
    errors.add(error);
    super.onError(bloc, error, stackTrace);
  }
}
