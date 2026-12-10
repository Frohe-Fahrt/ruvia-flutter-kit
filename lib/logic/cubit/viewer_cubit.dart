import "package:bloc/bloc.dart";
import "package:equatable/equatable.dart";
import "package:ruvia_kit/logic/models/user.dart";

part "viewer_state.dart";

/// Who is signed in. A core cubit: it is filled after sign-in and when the app starts
/// with a stored session, and emptied on sign-out.
class ViewerCubit extends Cubit<ViewerState> {
  ViewerCubit() : super(const ViewerState());

  void updateViewer({required User viewer}) {
    emit(state.copyWith(viewer: viewer));
  }

  void clearViewer() {
    emit(state.copyWith(clearViewer: true));
  }
}
