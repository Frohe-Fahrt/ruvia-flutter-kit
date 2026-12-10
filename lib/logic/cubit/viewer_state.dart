part of "viewer_cubit.dart";

class ViewerState extends Equatable {
  final User? viewer;

  const ViewerState({this.viewer});

  ViewerState copyWith({User? viewer, bool clearViewer = false}) {
    return ViewerState(viewer: clearViewer ? null : (viewer ?? this.viewer));
  }

  @override
  List<Object?> get props => [viewer];
}
