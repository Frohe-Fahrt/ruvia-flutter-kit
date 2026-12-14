import "package:equatable/equatable.dart";
import "package:ruvia_kit/logic/models/enums/stop_place_kind.dart";
import "package:ruvia_kit/logic/models/stop_place.dart";

/// How a [RuviaMapArea] is drawn.
enum RuviaMapAreaType {
  /// An area as it is: a surface in primary with a solid outline.
  regular,

  /// A surface with a problem: in error, with a dashed outline.
  faulty,
}

/// A surface to draw on a `RuviaAreaMap`: [geometry] is a GeoJSON Polygon or
/// MultiPolygon in WGS 84, positions as `[longitude, latitude]`.
class RuviaMapArea extends Equatable {
  final Map<String, dynamic> geometry;
  final RuviaMapAreaType type;

  /// A short name the map writes in the middle of the area, such as a fare zone's.
  final String? label;

  const RuviaMapArea({required this.geometry, this.type = RuviaMapAreaType.regular, this.label});

  @override
  List<Object?> get props => [geometry, type, label];
}

/// A place to point at on a `RuviaAreaMap`, such as where a polygon crosses itself:
/// drawn as a ring in error.
class RuviaMapPoint extends Equatable {
  final double latitude;
  final double longitude;

  const RuviaMapPoint({required this.latitude, required this.longitude});

  @override
  List<Object?> get props => [latitude, longitude];
}

/// What a [RuviaMapMarker] marks: an end of a trip, the vehicle driving it, or a stop
/// place.
enum RuviaMapMarkerType {
  /// Where the trip starts: a dot in green.
  pickUp,

  /// Where the trip ends: a dot in ink with a light centre.
  dropOff,

  /// Where the vehicle is: a larger dot in gold with an ink centre, above the stops.
  vehicle,

  /// A stop with a sign: a disc in the stop colour with an H, below a trip's ends.
  stopPlace,

  /// A virtual stop, a place to stop without a sign: a smaller ring in the stop colour.
  virtualStopPlace,
}

/// The pick-up or the drop-off of a trip, its vehicle or a stop place, to mark on a
/// `RuviaAreaMap`.
class RuviaMapMarker extends Equatable {
  final double latitude;
  final double longitude;
  final RuviaMapMarkerType type;

  /// A short text the map writes to the right of the marker, such as a vehicle's plate.
  final String? label;

  const RuviaMapMarker({required this.latitude, required this.longitude, required this.type, this.label});

  /// The marker of [stopPlace], by its kind, with its name as the label unless it is not
  /// [labelled].
  RuviaMapMarker.atStopPlace(StopPlace stopPlace, {bool labelled = true})
    : latitude = stopPlace.latitude,
      longitude = stopPlace.longitude,
      type = stopPlace.kind == StopPlaceKind.virtualStop ? RuviaMapMarkerType.virtualStopPlace : RuviaMapMarkerType.stopPlace,
      label = labelled ? stopPlace.name : null;

  @override
  List<Object?> get props => [latitude, longitude, type, label];
}
