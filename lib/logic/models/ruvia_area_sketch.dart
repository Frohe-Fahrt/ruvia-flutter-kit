import "package:equatable/equatable.dart";
import "package:ruvia_kit/presentation/components/map/ruvia_map_area.dart";

/// A point of a [RuviaAreaSketch]: the [index]th point of its [part]th surface.
class RuviaSketchVertex extends Equatable {
  final int part;
  final int index;

  const RuviaSketchVertex({required this.part, required this.index});

  @override
  List<Object?> get props => [part, index];
}

/// A surface of a [RuviaAreaSketch]: its points in order around it, and whether its line
/// is closed, from the last point back to the first.
class RuviaSketchPart extends Equatable {
  final List<RuviaMapPoint> points;
  final bool closed;

  const RuviaSketchPart({this.points = const [], this.closed = false});

  RuviaSketchPart copyWith({List<RuviaMapPoint>? points, bool? closed}) {
    return RuviaSketchPart(points: points ?? this.points, closed: closed ?? this.closed);
  }

  @override
  List<Object?> get props => [points, closed];
}

/// An area drawn on a map point by point: surfaces whose lines are closed and, last, at
/// most one whose line is still being drawn. Every change returns a new sketch; a change
/// that does not apply, such as to a point that is not there, returns the sketch as it was.
class RuviaAreaSketch extends Equatable {
  /// The fewest points a surface has.
  static const int minimumPoints = 3;

  final List<RuviaSketchPart> parts;

  const RuviaAreaSketch({this.parts = const []});

  /// The sketch of a GeoJSON Polygon or MultiPolygon, to change it: a surface for each
  /// polygon. Null for one with a hole, with more than [maxPoints] points, with a ring of
  /// fewer than [minimumPoints] points, or of another kind.
  static RuviaAreaSketch? fromGeometry(Map<String, dynamic> geometry, {int maxPoints = 500}) {
    final coordinates = geometry["coordinates"];
    if (coordinates is! List) return null;
    final polygons = switch (geometry["type"]) {
      "Polygon" => [coordinates],
      "MultiPolygon" => coordinates,
      _ => null,
    };
    if (polygons == null || polygons.isEmpty) return null;

    final parts = <RuviaSketchPart>[];
    for (final polygon in polygons) {
      if (polygon is! List || polygon.length != 1) return null;
      final points = _ringPoints(polygon.first);
      if (points == null || points.length < minimumPoints) return null;
      parts.add(RuviaSketchPart(points: points, closed: true));
    }
    final sketch = RuviaAreaSketch(parts: parts);

    return sketch.pointCount > maxPoints ? null : sketch;
  }

  bool get isEmpty => parts.isEmpty;

  /// Whether the last surface's line is still being drawn.
  bool get isDrawing => parts.isNotEmpty && !parts.last.closed;

  /// Whether every surface is closed, and there is one at least.
  bool get isComplete => parts.isNotEmpty && !isDrawing;

  /// The surfaces whose lines are closed.
  int get closedPartCount => parts.where((part) => part.closed).length;

  int get pointCount => parts.fold(0, (sum, part) => sum + part.points.length);

  /// Whether the line being drawn has the points to close.
  bool get canClose => isDrawing && parts.last.points.length >= minimumPoints;

  /// Whether [vertex] is the first point of the line being drawn, which closes it.
  bool isStartOfDrawing(RuviaSketchVertex vertex) => isDrawing && vertex.part == parts.length - 1 && vertex.index == 0;

  /// Whether [vertex] can go: a closed surface keeps [minimumPoints].
  bool canRemovePoint(RuviaSketchVertex vertex) {
    if (!_has(vertex)) return false;
    final part = parts[vertex.part];

    return !part.closed || part.points.length > minimumPoints;
  }

  /// [point] at the end of the line being drawn, or as the first point of a new one.
  RuviaAreaSketch addPoint(RuviaMapPoint point) {
    if (!isDrawing) {
      final started = RuviaSketchPart(points: [point]);
      return RuviaAreaSketch(parts: [...parts, started]);
    }
    final drawing = parts.last;

    return _withPart(parts.length - 1, drawing.copyWith(points: [...drawing.points, point]));
  }

  /// Closes the line being drawn into a surface, once it has [minimumPoints].
  RuviaAreaSketch close() {
    if (!canClose) return this;

    return _withPart(parts.length - 1, parts.last.copyWith(closed: true));
  }

  /// Takes back the last point of the line being drawn; the line goes with its only point.
  RuviaAreaSketch removeLastPoint() {
    if (!isDrawing) return this;

    return removePoint(RuviaSketchVertex(part: parts.length - 1, index: parts.last.points.length - 1));
  }

  RuviaAreaSketch movePoint(RuviaSketchVertex vertex, RuviaMapPoint point) {
    if (!_has(vertex)) return this;
    final part = parts[vertex.part];
    final points = [...part.points]..[vertex.index] = point;

    return _withPart(vertex.part, part.copyWith(points: points));
  }

  /// [point] in the line right after [after].
  RuviaAreaSketch insertPoint(RuviaSketchVertex after, RuviaMapPoint point) {
    if (!_has(after)) return this;
    final part = parts[after.part];
    final points = [...part.points]..insert(after.index + 1, point);

    return _withPart(after.part, part.copyWith(points: points));
  }

  /// Takes [vertex] out, as [canRemovePoint] allows; a line being drawn goes with its last point.
  RuviaAreaSketch removePoint(RuviaSketchVertex vertex) {
    if (!canRemovePoint(vertex)) return this;
    final part = parts[vertex.part];
    final points = [...part.points]..removeAt(vertex.index);
    if (points.isEmpty) return removePart(vertex.part);

    return _withPart(vertex.part, part.copyWith(points: points));
  }

  RuviaAreaSketch removePart(int part) {
    if (part < 0 || part >= parts.length) return this;

    return RuviaAreaSketch(parts: [...parts]..removeAt(part));
  }

  /// The closed surfaces as a GeoJSON MultiPolygon in WGS 84, each ring ending where it
  /// starts; null with none.
  Map<String, dynamic>? toGeometry() {
    final closed = parts.where((part) => part.closed).toList();
    if (closed.isEmpty) return null;

    return {
      "type": "MultiPolygon",
      "coordinates": [
        for (final part in closed)
          [
            [
              for (final point in [...part.points, part.points.first]) [point.longitude, point.latitude],
            ],
          ],
      ],
    };
  }

  bool _has(RuviaSketchVertex vertex) {
    if (vertex.part < 0 || vertex.part >= parts.length) return false;

    return vertex.index >= 0 && vertex.index < parts[vertex.part].points.length;
  }

  RuviaAreaSketch _withPart(int index, RuviaSketchPart part) => RuviaAreaSketch(parts: [...parts]..[index] = part);

  // A ring's positions without the last, which repeats the first; null when one is not two numbers.
  static List<RuviaMapPoint>? _ringPoints(Object? ring) {
    if (ring is! List) return null;
    final points = <RuviaMapPoint>[];
    for (final position in ring) {
      if (position is! List || position.length < 2 || position[0] is! num || position[1] is! num) return null;
      points.add(RuviaMapPoint(latitude: (position[1] as num).toDouble(), longitude: (position[0] as num).toDouble()));
    }
    if (points.length > 1 && points.first == points.last) points.removeLast();

    return points;
  }

  @override
  List<Object?> get props => [parts];
}
