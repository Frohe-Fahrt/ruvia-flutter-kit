import "package:equatable/equatable.dart";
import "package:ruvia_kit/logic/models/enums/stop_place_kind.dart";
import "package:ruvia_kit/logic/models/train_station.dart";

/// A stop place of the installation, where a service that runs from stops picks
/// passengers up and sets them down: its name, its kind, its DHID in the German central
/// stop register when it has one, and where it is, in WGS 84. A connection hub, where
/// passengers change to a bus or a train, has the minutes they need to change there, and
/// may carry the railway station whose trains RUVIA reads.
class StopPlace extends Equatable {
  final String id;
  final String name;
  final StopPlaceKind kind;
  final String? nationalId;
  final double latitude;
  final double longitude;

  /// The minutes to change to a bus or a train here, 1 to 60; null when the stop place is
  /// no connection hub.
  final int? connectionBufferMinutes;

  /// The railway station whose trains RUVIA reads here; null when the stop place carries
  /// none, or the query did not ask for it, as only the portal can.
  final TrainStation? trainStation;

  const StopPlace({
    required this.id,
    required this.name,
    required this.kind,
    this.nationalId,
    required this.latitude,
    required this.longitude,
    this.connectionBufferMinutes,
    this.trainStation,
  });

  /// Whether passengers change to a bus or a train here.
  bool get isConnectionHub => connectionBufferMinutes != null;

  static StopPlace fromMap(Map<String, dynamic> map) {
    return StopPlace(
      id: map["id"],
      name: map["name"],
      kind: StopPlaceKind.fromString(map["kind"]),
      nationalId: map["nationalId"],
      latitude: (map["latitude"] as num).toDouble(),
      longitude: (map["longitude"] as num).toDouble(),
      connectionBufferMinutes: map["connectionBufferMinutes"],
      trainStation: map["trainStation"] == null ? null : TrainStation.fromMap(map["trainStation"]),
    );
  }

  @override
  List<Object?> get props => [id, name, kind, nationalId, latitude, longitude, connectionBufferMinutes, trainStation];
}
