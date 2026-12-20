import "package:equatable/equatable.dart";
import "package:ruvia_kit/logic/models/enums/stop_place_kind.dart";
import "package:ruvia_kit/logic/models/stop_place.dart";

/// How a [RuviaMapArea] is drawn.
enum RuviaMapAreaType {
  /// An area as it is: a surface in primary with a solid outline.
  regular,

  /// A surface with a problem: in error, with a dashed outline.
  faulty,

  /// A surface that belongs to an area only at certain times: in gold, with a dashed
  /// outline in ink, cut out of the dimmed map like a regular one.
  timed,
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

/// What a [RuviaMapMarker] marks: an end of a trip, the vehicle driving it, a vehicle
/// among many by how it does, or a stop place.
enum RuviaMapMarkerType {
  /// Where the trip starts: a dot in green.
  pickUp,

  /// Where the trip ends: a dot in ink with a light centre.
  dropOff,

  /// Where the vehicle of a ride is: the largest badge, in gold with a bus in navy, above
  /// the stops.
  vehicle,

  /// A vehicle among many that runs as planned: the smallest badge, in primary with a bus
  /// in its contrast colour, below every other vehicle.
  vehicleCalm,

  /// A vehicle that deviates, such as one running late or without a position: a badge in
  /// gold with a bus in navy on a halo of gold, above the calm ones.
  vehicleWarning,

  /// A vehicle in trouble, such as one whose driver called for help or that broke down: a
  /// badge in the error colour on a halo of it, above every other vehicle.
  vehicleAlert,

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

  /// What `RuviaAreaMap.onMarkerTap` hands back when the marker is tapped, such as the id
  /// of the shift a vehicle drives; a marker without one takes no tap.
  final String? id;

  /// The way a vehicle goes, in degrees clockwise from north: its badge points it. A
  /// vehicle without one, such as one standing, has a round badge.
  final double? heading;

  const RuviaMapMarker({required this.latitude, required this.longitude, required this.type, this.label, this.id, this.heading});

  /// The marker of [stopPlace], by its kind, with its name as the label unless it is not
  /// [labelled].
  RuviaMapMarker.atStopPlace(StopPlace stopPlace, {bool labelled = true})
    : latitude = stopPlace.latitude,
      longitude = stopPlace.longitude,
      type = stopPlace.kind == StopPlaceKind.virtualStop ? RuviaMapMarkerType.virtualStopPlace : RuviaMapMarkerType.stopPlace,
      label = labelled ? stopPlace.name : null,
      id = null,
      heading = null;

  @override
  List<Object?> get props => [latitude, longitude, type, label, id, heading];
}

/// How a [RuviaMapRoute] runs.
enum RuviaMapRouteType {
  /// Along the roads: a solid line in the route colour on a band of the surface, with
  /// arrows in the surface colour.
  road,

  /// The straight line, for a trip with no road to show: dotted in the route colour, with
  /// arrows in it.
  straight,
}

/// The way of a trip from its pick-up to its drop-off, to draw on a `RuviaAreaMap` with
/// arrows that point the way it goes.
class RuviaMapRoute extends Equatable {
  /// The positions in the order the trip passes them.
  final List<RuviaMapPoint> path;
  final RuviaMapRouteType type;

  const RuviaMapRoute({required this.path, this.type = RuviaMapRouteType.road});

  /// The way of a trip from [pickUp] to [dropOff]: along [lineString], a GeoJSON
  /// LineString with positions as `[longitude, latitude]`, such as the roads an offer or
  /// a booking has as its `route`, and the straight line between the two without one,
  /// or with fewer than two positions in it. A position that is not two numbers is
  /// skipped.
  static RuviaMapRoute ofTrip({required RuviaMapPoint pickUp, required RuviaMapPoint dropOff, Map<String, dynamic>? lineString}) {
    final coordinates = lineString?["type"] == "LineString" ? lineString!["coordinates"] : null;
    final path = [
      if (coordinates is List)
        for (final position in coordinates)
          if (position is List && position.length >= 2 && position[0] is num && position[1] is num)
            RuviaMapPoint(latitude: (position[1] as num).toDouble(), longitude: (position[0] as num).toDouble()),
    ];
    if (path.length < 2) return RuviaMapRoute(path: [pickUp, dropOff], type: RuviaMapRouteType.straight);

    return RuviaMapRoute(path: path);
  }

  @override
  List<Object?> get props => [path, type];
}
