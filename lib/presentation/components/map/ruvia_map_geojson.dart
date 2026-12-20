import "dart:math";

import "package:clipper2/clipper2.dart";
import "package:maplibre_gl/maplibre_gl.dart";
import "package:ruvia_kit/presentation/components/map/ruvia_map_area.dart";

/// Positions in hundred-thousandths of a degree, about a metre: whole numbers for the
/// clipping, whose products stay exact in a browser, where numbers are doubles.
const double _maskScale = 100000;

/// The world as far as a web map shows it, north and south, as the ring the mask starts from.
const double _worldLatitude = 85.0511;

/// The [areas] as one GeoJSON FeatureCollection, each feature with its type in the
/// property `type` (`regular`, `faulty` or `timed`), for a GeoJSON source of the map.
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

/// Everything outside the regular and timed [areas] as one GeoJSON FeatureCollection, for
/// a fill that dims the map around them: a MultiPolygon of the world with every such
/// area cut out, areas that overlap or touch cut out as one, and a hole of an area dimmed
/// again. Faulty areas cut nothing. With no area to cut out there is nothing to dim, and
/// the collection has no feature.
Map<String, dynamic> maskFeatureCollection(List<RuviaMapArea> areas) {
  final cutOut = [
    for (final area in areas)
      if (area.type != RuviaMapAreaType.faulty)
        for (final polygon in _polygons(area.geometry))
          for (final (index, ring) in polygon.indexed)
            if (_path(ring) case final path?) _wound(path, positive: index == 0),
  ];
  final polygons = cutOut.isEmpty ? const <List<List<List<double>>>>[] : _maskPolygons(cutOut);

  return {
    "type": "FeatureCollection",
    "features": [
      if (polygons.isNotEmpty)
        {
          "type": "Feature",
          "properties": const <String, dynamic>{},
          "geometry": {"type": "MultiPolygon", "coordinates": polygons},
        },
    ],
  };
}

/// The labels of [areas] as one GeoJSON FeatureCollection of Points, each with its text
/// in the property `label`: one for each area with a label, in the middle of its largest
/// polygon. An area without a polygon has nowhere to write it.
Map<String, dynamic> areaLabelsFeatureCollection(List<RuviaMapArea> areas) {
  return {
    "type": "FeatureCollection",
    "features": [
      for (final area in areas)
        if ((area.label, labelPosition(area.geometry)) case (final label?, final position?))
          {
            "type": "Feature",
            "properties": {"label": label},
            "geometry": {
              "type": "Point",
              "coordinates": [position.longitude, position.latitude],
            },
          },
    ],
  };
}

/// Where to write the name of an area of [geometry], in its largest polygon: at the
/// centroid of the outer ring where that lies on the polygon, else in the middle of the
/// polygon's widest stretch along the centroid's line of latitude, the westernmost of
/// equals, such as for a zone that rings a town, whose centroid lies in the town; at the
/// middle of the outer ring's box when the ring encloses nothing; null for a geometry
/// without a polygon.
LatLng? labelPosition(Map<String, dynamic> geometry) {
  final polygons = [
    for (final polygon in _polygons(geometry))
      if (polygon.isNotEmpty) [for (final ring in polygon) _positions(ring).toList()],
  ].where((rings) => rings.first.isNotEmpty);
  if (polygons.isEmpty) return null;

  final largest = polygons.reduce((largest, rings) => _signedArea(rings.first).abs() > _signedArea(largest.first).abs() ? rings : largest);
  final centroid = _centroid(largest.first);
  if (centroid == null) return _boxMiddle(largest.first);
  if (_inside(centroid, largest)) return centroid;
  return _widestMiddle(centroid, largest);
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

/// The [markers] as one GeoJSON FeatureCollection of Points, each with its type's name in
/// the property `type`, its place in [markers] in the property `order` and, when it has
/// one, its label in the property `label` and its heading in the property `heading`. A
/// marker with an id has it as the feature's id, and the property `tappable`.
Map<String, dynamic> markersFeatureCollection(List<RuviaMapMarker> markers) {
  return {
    "type": "FeatureCollection",
    "features": [
      for (final (order, marker) in markers.indexed)
        {
          "type": "Feature",
          if (marker.id != null) "id": marker.id,
          "properties": {
            "type": marker.type.name,
            "order": order,
            if (marker.label != null) "label": marker.label,
            if (marker.id != null) "tappable": true,
            if (marker.heading != null) "heading": marker.heading,
          },
          "geometry": {
            "type": "Point",
            "coordinates": [marker.longitude, marker.latitude],
          },
        },
    ],
  };
}

/// The [routes] as one GeoJSON FeatureCollection of LineStrings, each with its type in
/// the property `type` (`road` or `straight`). A route of fewer than two positions has
/// no line and is left out.
Map<String, dynamic> routesFeatureCollection(List<RuviaMapRoute> routes) {
  return {
    "type": "FeatureCollection",
    "features": [
      for (final route in routes)
        if (route.path.length >= 2)
          {
            "type": "Feature",
            "properties": {"type": route.type.name},
            "geometry": {
              "type": "LineString",
              "coordinates": [
                for (final point in route.path) [point.longitude, point.latitude],
              ],
            },
          },
    ],
  };
}

/// The smallest box around every position of [areas], every one of [points], every one
/// of [markers] and of the paths of [routes], or null when there is none. A position
/// that is not two numbers is skipped.
LatLngBounds? boundsOf(List<RuviaMapArea> areas, List<RuviaMapPoint> points, {List<RuviaMapMarker> markers = const [], List<RuviaMapRoute> routes = const []}) {
  final positions = [
    for (final area in areas) ..._positions(area.geometry["coordinates"]),
    for (final point in points) LatLng(point.latitude, point.longitude),
    for (final marker in markers) LatLng(marker.latitude, marker.longitude),
    for (final route in routes)
      for (final point in route.path) LatLng(point.latitude, point.longitude),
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

// Twice the area a ring encloses, by the shoelace formula, in square degrees: the sign
// says which way it winds.
double _signedArea(List<LatLng> ring) {
  var twice = 0.0;
  for (var index = 0; index < ring.length; index++) {
    final current = ring[index];
    final next = ring[(index + 1) % ring.length];
    twice += current.longitude * next.latitude - next.longitude * current.latitude;
  }
  return twice;
}

// The centroid of the surface a ring encloses, or null when it encloses none.
LatLng? _centroid(List<LatLng> ring) {
  final twiceArea = _signedArea(ring);
  if (twiceArea == 0) return null;

  var longitude = 0.0;
  var latitude = 0.0;
  for (var index = 0; index < ring.length; index++) {
    final current = ring[index];
    final next = ring[(index + 1) % ring.length];
    final cross = current.longitude * next.latitude - next.longitude * current.latitude;
    longitude += (current.longitude + next.longitude) * cross;
    latitude += (current.latitude + next.latitude) * cross;
  }
  return LatLng(latitude / (3 * twiceArea), longitude / (3 * twiceArea));
}

// Whether [point] lies on the surface of a polygon's [rings] by the even-odd rule: the
// outer ring takes it in, a hole leaves it out.
bool _inside(LatLng point, List<List<LatLng>> rings) {
  var inside = false;
  for (final ring in rings) {
    for (var index = 0; index < ring.length; index++) {
      if (_crossing(ring[index], ring[(index + 1) % ring.length], point.latitude) case final longitude? when point.longitude < longitude) {
        inside = !inside;
      }
    }
  }
  return inside;
}

// The middle of the widest stretch of a polygon's [rings] along the line of latitude
// through [point]: the line enters and leaves the surface by turns, holes included.
LatLng _widestMiddle(LatLng point, List<List<LatLng>> rings) {
  final crossings = [
    for (final ring in rings)
      for (var index = 0; index < ring.length; index++) ?_crossing(ring[index], ring[(index + 1) % ring.length], point.latitude),
  ]..sort();
  var widest = (point.longitude, point.longitude);
  for (var index = 0; index + 1 < crossings.length; index += 2) {
    if (crossings[index + 1] - crossings[index] > widest.$2 - widest.$1) widest = (crossings[index], crossings[index + 1]);
  }
  return LatLng(point.latitude, (widest.$1 + widest.$2) / 2);
}

// The longitude where the side from [from] to [to] crosses the line of [latitude], or
// null where it does not: a side counts its southern end and not its northern one, so
// a line through a corner crosses once.
double? _crossing(LatLng from, LatLng to, double latitude) {
  if ((from.latitude > latitude) == (to.latitude > latitude)) return null;
  return from.longitude + (latitude - from.latitude) * (to.longitude - from.longitude) / (to.latitude - from.latitude);
}

LatLng _boxMiddle(List<LatLng> ring) {
  final latitudes = ring.map((position) => position.latitude);
  final longitudes = ring.map((position) => position.longitude);
  return LatLng((latitudes.reduce(min) + latitudes.reduce(max)) / 2, (longitudes.reduce(min) + longitudes.reduce(max)) / 2);
}

// The rings of a Polygon or MultiPolygon; anything that is not a list is skipped.
Iterable<List<dynamic>> _rings(Map<String, dynamic> geometry) sync* {
  for (final polygon in _polygons(geometry)) {
    yield* polygon;
  }
}

// The polygons of a Polygon or MultiPolygon, each as its rings, the outer one first;
// anything that is not a list is skipped.
Iterable<List<List<dynamic>>> _polygons(Map<String, dynamic> geometry) sync* {
  final coordinates = geometry["coordinates"];
  if (coordinates is! List) return;
  final polygons = switch (geometry["type"]) {
    "Polygon" => [coordinates],
    "MultiPolygon" => coordinates,
    _ => const <dynamic>[],
  };
  for (final polygon in polygons) {
    if (polygon is! List) continue;
    yield [
      for (final ring in polygon)
        if (ring is List) ring,
    ];
  }
}

// A ring as a path for the clipping, or null when it encloses nothing: fewer than three
// positions. An area of such rings alone cuts nothing out, so it dims nothing either.
Path64? _path(List<dynamic> ring) {
  final path = [
    for (final position in ring)
      if (position is List && position.length >= 2 && position[0] is num && position[1] is num)
        Point64(((position[0] as num) * _maskScale).round(), ((position[1] as num) * _maskScale).round()),
  ];
  return path.length < 3 ? null : path;
}

// GeoJSON does not hold every file to its winding, so each ring is wound anew: an outer
// ring counts its inside once, a hole takes it away again, and where areas overlap the
// count only grows.
Path64 _wound(Path64 path, {required bool positive}) => path.isPositive == positive ? path : path.reversed.toList();

// The world minus the rings, as GeoJSON polygons whose first ring is the outer one.
List<List<List<List<double>>>> _maskPolygons(List<Path64> cutOut) {
  final north = (_worldLatitude * _maskScale).round();
  final east = (180 * _maskScale).round();
  final clipper = Clipper64()
    ..addSubject([Point64(-east, -north), Point64(east, -north), Point64(east, north), Point64(-east, north)])
    ..addClips(cutOut);
  final tree = clipper.executeTree(ClipType.difference, FillRule.nonZero)?.tree;
  if (tree == null) return const [];

  final polygons = <List<List<List<double>>>>[];
  // The tree nests an outer ring's holes under it, and a surface inside a hole under
  // the hole.
  void collect(PolyPath64 outer) {
    polygons.add([_closedRing(outer.polygon!), for (final hole in outer.children) _closedRing(hole.polygon!)]);
    for (final hole in outer.children) {
      hole.children.forEach(collect);
    }
  }

  tree.children.forEach(collect);
  return polygons;
}

// A path back in degrees, as a GeoJSON ring: its last position is its first.
List<List<double>> _closedRing(Path64 path) => [
  for (final point in [...path, path.first]) [point.x / _maskScale, point.y / _maskScale],
];
