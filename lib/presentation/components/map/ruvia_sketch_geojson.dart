import "package:ruvia_kit/logic/models/ruvia_area_sketch.dart";
import "package:ruvia_kit/presentation/components/map/ruvia_map_area.dart";

/// What a handle of a sketch on the map is.
enum RuviaSketchHandleKind {
  /// A point of a surface or of the line being drawn.
  vertex,

  /// The first point of the line being drawn, which closes it.
  start,

  /// The point the user picked.
  selected,

  /// The middle of a side, where a new point can go.
  midpoint,
}

/// A handle the user tapped or dragged on a sketch map: a point of the sketch, or the
/// middle of the side that starts at [vertex].
typedef RuviaSketchHandle = ({RuviaSketchVertex vertex, bool midpoint});

/// The closed surfaces of [sketch] as GeoJSON Polygons, with `type` `faulty` when the
/// sketch has a problem, else `regular`.
Map<String, dynamic> sketchAreasFeatureCollection(RuviaAreaSketch sketch, {bool faulty = false}) {
  return {
    "type": "FeatureCollection",
    "features": [
      for (final part in sketch.parts)
        if (part.closed)
          {
            "type": "Feature",
            "properties": {"type": _type(faulty)},
            "geometry": {
              "type": "Polygon",
              "coordinates": [
                _positions([...part.points, part.points.first]),
              ],
            },
          },
    ],
  };
}

/// The lines of [sketch] as GeoJSON LineStrings with `kind` `line`: the line being drawn,
/// and the ring of each surface, which shows even when MapLibre drops a surface whose
/// ring crosses itself. While the pointer is at [cursor], one more from the last point of
/// the line being drawn to there, with `kind` `cursor`.
Map<String, dynamic> sketchLinesFeatureCollection(RuviaAreaSketch sketch, {bool faulty = false, RuviaMapPoint? cursor}) {
  final drawing = sketch.isDrawing ? sketch.parts.last : null;

  return {
    "type": "FeatureCollection",
    "features": [
      for (final part in sketch.parts)
        if (part.points.length > 1)
          {
            "type": "Feature",
            "properties": {"type": _type(faulty), "kind": "line"},
            "geometry": {
              "type": "LineString",
              "coordinates": _positions([...part.points, if (part.closed) part.points.first]),
            },
          },
      if (drawing != null && cursor != null)
        {
          "type": "Feature",
          "properties": {"type": _type(faulty), "kind": "cursor"},
          "geometry": {
            "type": "LineString",
            "coordinates": _positions([drawing.points.last, cursor]),
          },
        },
    ],
  };
}

/// The handles of [sketch] as GeoJSON Points: each point, and the middle of each side,
/// with its `kind` and, as feature id, what [sketchHandleOf] reads back. Every handle
/// can be dragged.
Map<String, dynamic> sketchHandlesFeatureCollection(RuviaAreaSketch sketch, {RuviaSketchVertex? selected}) {
  final features = <Map<String, dynamic>>[];
  for (var p = 0; p < sketch.parts.length; p++) {
    final part = sketch.parts[p];
    final sides = part.closed ? part.points.length : part.points.length - 1;
    for (var i = 0; i < sides; i++) {
      final from = part.points[i];
      final to = part.points[(i + 1) % part.points.length];
      final middle = RuviaMapPoint(latitude: (from.latitude + to.latitude) / 2, longitude: (from.longitude + to.longitude) / 2);
      features.add(_handle("m:$p:$i", RuviaSketchHandleKind.midpoint, middle));
    }
    for (var i = 0; i < part.points.length; i++) {
      final vertex = RuviaSketchVertex(part: p, index: i);
      final kind = switch (vertex) {
        _ when vertex == selected => RuviaSketchHandleKind.selected,
        _ when sketch.isStartOfDrawing(vertex) => RuviaSketchHandleKind.start,
        _ => RuviaSketchHandleKind.vertex,
      };
      features.add(_handle("v:$p:$i", kind, part.points[i]));
    }
  }

  return {"type": "FeatureCollection", "features": features};
}

/// The handle a feature id of [sketchHandlesFeatureCollection] names, or null for any
/// other id.
RuviaSketchHandle? sketchHandleOf(String id) {
  final parts = id.split(":");
  if (parts.length != 3 || (parts[0] != "v" && parts[0] != "m")) return null;
  final part = int.tryParse(parts[1]);
  final index = int.tryParse(parts[2]);
  if (part == null || index == null) return null;

  return (vertex: RuviaSketchVertex(part: part, index: index), midpoint: parts[0] == "m");
}

/// Every point of [sketch], to frame it.
List<RuviaMapPoint> sketchPoints(RuviaAreaSketch sketch) => [for (final part in sketch.parts) ...part.points];

Map<String, dynamic> _handle(String id, RuviaSketchHandleKind kind, RuviaMapPoint point) {
  return {
    "type": "Feature",
    "id": id,
    "properties": {"kind": kind.name, "draggable": true},
    "geometry": {
      "type": "Point",
      "coordinates": [point.longitude, point.latitude],
    },
  };
}

List<List<double>> _positions(List<RuviaMapPoint> points) => [
  for (final point in points) [point.longitude, point.latitude],
];

String _type(bool faulty) => (faulty ? RuviaMapAreaType.faulty : RuviaMapAreaType.regular).name;
