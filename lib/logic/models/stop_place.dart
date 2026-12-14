import "package:equatable/equatable.dart";
import "package:ruvia_kit/logic/models/enums/stop_place_kind.dart";

/// A stop place of the installation, where a service that runs from stops picks
/// passengers up and sets them down: its name, its kind, its DHID in the German central
/// stop register when it has one, and where it is, in WGS 84.
class StopPlace extends Equatable {
  final String id;
  final String name;
  final StopPlaceKind kind;
  final String? nationalId;
  final double latitude;
  final double longitude;

  const StopPlace({required this.id, required this.name, required this.kind, this.nationalId, required this.latitude, required this.longitude});

  static StopPlace fromMap(Map<String, dynamic> map) {
    return StopPlace(
      id: map["id"],
      name: map["name"],
      kind: StopPlaceKind.fromString(map["kind"]),
      nationalId: map["nationalId"],
      latitude: (map["latitude"] as num).toDouble(),
      longitude: (map["longitude"] as num).toDouble(),
    );
  }

  @override
  List<Object?> get props => [id, name, kind, nationalId, latitude, longitude];
}
