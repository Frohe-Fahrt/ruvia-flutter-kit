import "package:equatable/equatable.dart";
import "package:ruvia_kit/logic/models/stop_place.dart";

/// A stop place near a place, with the walk to it on foot: [walkMetres] long, taking
/// [walkSeconds].
class NearbyStopPlace extends Equatable {
  final StopPlace stopPlace;
  final int walkMetres;
  final int walkSeconds;

  const NearbyStopPlace({required this.stopPlace, required this.walkMetres, required this.walkSeconds});

  static NearbyStopPlace fromMap(Map<String, dynamic> map) {
    return NearbyStopPlace(stopPlace: StopPlace.fromMap(map["stopPlace"]), walkMetres: map["walkMetres"], walkSeconds: map["walkSeconds"]);
  }

  @override
  List<Object?> get props => [stopPlace, walkMetres, walkSeconds];
}
