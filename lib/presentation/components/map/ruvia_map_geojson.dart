import "package:maplibre_gl/maplibre_gl.dart";
import "package:ruvia_kit/presentation/components/map/ruvia_map_area.dart";

/// The [areas] as one GeoJSON FeatureCollection, each feature with its type in the
/// property `type` (`regular` or `faulty`), for a GeoJSON source of the map.
Map<String, dynamic> areasFeatureCollection(List<RuviaMapArea> areas) {
  return {
    "type": "FeatureCollection",
    "features": [
      for (final area in areas)
        {
          "type": "Feature",
          "properties": {"type": area.type.name},
          "geometry": area.geometry,
        },
    ],
  };
}

/// Every ring of [areas] as a GeoJSON LineString, with its area's type in the property
/// `type`. MapLibre drops a surface whose ring crosses itself into no area at all, such as
/// a bow tie; its rings drawn as lines still show.
Map<String, dynamic> outlinesFeatureCollection(List<RuviaMapArea> areas) {
  return {
    "type": "FeatureCollection",
    "features": [
      for (final area in areas)
        for (final ring in _rings(area.geometry))
          {
            "type": "Feature",
            "properties": {"type": area.type.name},
            "geometry": {"type": "LineString", "coordinates": ring},
          },
    ],
  };
}

/// The [points] as one GeoJSON FeatureCollection of Points.
Map<String, dynamic> pointsFeatureCollection(List<RuviaMapPoint> points) {
  return {
    "type": "FeatureCollection",
    "features": [
      for (final point in points)
        {
          "type": "Feature",
          "properties": const <String, dynamic>{},
          "geometry": {
            "type": "Point",
            "coordinates": [point.longitude, point.latitude],
          },
        },
    ],
  };
}

/// The [markers] as one GeoJSON FeatureCollection of Points, each with its type in the
/// property `type` (`pickUp`, `dropOff` or `vehicle`) and, when it has one, its label in
/// the property `label`.
Map<String, dynamic> markersFeatureCollection(List<RuviaMapMarker> markers) {
  return {
    "type": "FeatureCollection",
    "features": [
      for (final marker in markers)
        {
          "type": "Feature",
          "properties": {"type": marker.type.name, if (marker.label != null) "label": marker.label},
          "geometry": {
            "type": "Point",
            "coordinates": [marker.longitude, marker.latitude],
          },
        },
    ],
  };
}

/// The smallest box around every position of [areas], every one of [points] and every
/// one of [markers], or null when there is none. A position that is not two numbers is
/// skipped.
LatLngBounds? boundsOf(List<RuviaMapArea> areas, List<RuviaMapPoint> points, {List<RuviaMapMarker> markers = const []}) {
  final positions = [
    for (final area in areas) ..._positions(area.geometry["coordinates"]),
    for (final point in points) LatLng(point.latitude, point.longitude),
    for (final marker in markers) LatLng(marker.latitude, marker.longitude),
  ];
  if (positions.isEmpty) return null;

  var south = positions.first.latitude;
  var north = south;
  var west = positions.first.longitude;
  var east = west;
  for (final position in positions) {
    if (position.latitude < south) south = position.latitude;
    if (position.latitude > north) north = position.latitude;
    if (position.longitude < west) west = position.longitude;
    if (position.longitude > east) east = position.longitude;
  }
  return LatLngBounds(southwest: LatLng(south, west), northeast: LatLng(north, east));
}

// Coordinates nest lists of positions to any depth: a position is the innermost list,
// a longitude and a latitude.
Iterable<LatLng> _positions(Object? coordinates) sync* {
  if (coordinates is! List || coordinates.isEmpty) return;
  if (coordinates.length >= 2 && coordinates[0] is num && coordinates[1] is num) {
    yield LatLng((coordinates[1] as num).toDouble(), (coordinates[0] as num).toDouble());
    return;
  }
  for (final nested in coordinates) {
    yield* _positions(nested);
  }
}

// The rings of a Polygon or MultiPolygon; anything that is not a list is skipped.
Iterable<List<dynamic>> _rings(Map<String, dynamic> geometry) sync* {
  final coordinates = geometry["coordinates"];
  if (coordinates is! List) return;
  final polygons = switch (geometry["type"]) {
    "Polygon" => [coordinates],
    "MultiPolygon" => coordinates,
    _ => const <dynamic>[],
  };
  for (final polygon in polygons) {
    if (polygon is! List) continue;
    for (final ring in polygon) {
      if (ring is List) yield ring;
    }
  }
}
