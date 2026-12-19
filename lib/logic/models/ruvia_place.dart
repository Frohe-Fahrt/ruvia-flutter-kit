import "package:equatable/equatable.dart";
import "package:ruvia_kit/logic/models/enums/stop_place_kind.dart";
import "package:ruvia_kit/logic/models/nearby_stop_place.dart";

/// A place a trip can start or end at, as the API's `TripPlace` gives it: its address or
/// the name of its stop place on one line, and where it is, in WGS 84. At a stop place it
/// has the stop place's id and kind, and the walk to it from the address asked for when
/// the API chose the stop. The API's `Location`, of an address or a shift, has none of
/// them.
class RuviaPlace extends Equatable {
  final String label;
  final double latitude;
  final double longitude;

  /// The label's first part, the town, as the API's `TripPlace` names it apart; null
  /// where the API's type has none, or where it was not asked for.
  final String? town;

  /// What the label says after [town], such as the street; null when it names no more,
  /// and where [town] is null.
  final String? withinTown;

  final String? stopPlaceId;
  final StopPlaceKind? stopPlaceKind;
  final int? walkMetres;
  final int? walkSeconds;

  const RuviaPlace({
    required this.label,
    required this.latitude,
    required this.longitude,
    this.town,
    this.withinTown,
    this.stopPlaceId,
    this.stopPlaceKind,
    this.walkMetres,
    this.walkSeconds,
  });

  /// The place at [nearby]'s stop place, with the walk to it.
  RuviaPlace.atStopPlace(NearbyStopPlace nearby)
    : label = nearby.stopPlace.name,
      latitude = nearby.stopPlace.latitude,
      longitude = nearby.stopPlace.longitude,
      town = null,
      withinTown = null,
      stopPlaceId = nearby.stopPlace.id,
      stopPlaceKind = nearby.stopPlace.kind,
      walkMetres = nearby.walkMetres,
      walkSeconds = nearby.walkSeconds;

  /// Whether the place is a stop place.
  bool get atStopPlace => stopPlaceId != null;

  static RuviaPlace fromMap(Map<String, dynamic> map) {
    return RuviaPlace(
      label: map["label"],
      latitude: (map["latitude"] as num).toDouble(),
      longitude: (map["longitude"] as num).toDouble(),
      town: map["town"],
      withinTown: map["withinTown"],
      stopPlaceId: map["stopPlaceId"],
      stopPlaceKind: map["stopPlaceKind"] == null ? null : StopPlaceKind.fromString(map["stopPlaceKind"]),
      walkMetres: map["walkMetres"],
      walkSeconds: map["walkSeconds"],
    );
  }

  /// The place as the API's `TripPlaceInput` takes it, or its `LocationInput` when the
  /// place is no stop place.
  Map<String, dynamic> toJson() => {"label": label, "latitude": latitude, "longitude": longitude, if (stopPlaceId != null) "stopPlaceId": stopPlaceId};

  RuviaPlace copyWith({
    String? label,
    double? latitude,
    double? longitude,
    String? town,
    String? withinTown,
    String? stopPlaceId,
    StopPlaceKind? stopPlaceKind,
    int? walkMetres,
    int? walkSeconds,
  }) {
    return RuviaPlace(
      label: label ?? this.label,
      latitude: latitude ?? this.latitude,
      longitude: longitude ?? this.longitude,
      town: town ?? this.town,
      withinTown: withinTown ?? this.withinTown,
      stopPlaceId: stopPlaceId ?? this.stopPlaceId,
      stopPlaceKind: stopPlaceKind ?? this.stopPlaceKind,
      walkMetres: walkMetres ?? this.walkMetres,
      walkSeconds: walkSeconds ?? this.walkSeconds,
    );
  }

  @override
  List<Object?> get props => [label, latitude, longitude, town, withinTown, stopPlaceId, stopPlaceKind, walkMetres, walkSeconds];
}
