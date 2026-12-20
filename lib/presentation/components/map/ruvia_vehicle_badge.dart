import "dart:math";
import "dart:typed_data";

import "package:flutter/material.dart";
import "package:image/image.dart" as image;
import "package:ruvia_kit/config/ruvia_colors.dart";
import "package:ruvia_kit/presentation/components/map/ruvia_map_area.dart";

/// The side of the square a vehicle's badge is drawn on, in logical pixels: room around
/// the disc's centre, in its middle, for the tip, the outline and the shadow.
const double vehicleBadgeSquare = 48;

/// The side of the square a vehicle's car is drawn on, in the middle of its badge.
const double vehicleCarSquare = 16;

/// How far a badge's tip reaches beyond its disc, and the width of the outline around
/// both, in logical pixels.
const double _tipLength = 6;
const double _outline = 2;

/// The shadow below a badge: how far down it falls, how wide it fades out, and how dark
/// it is at most.
const double _shadowDrop = 1;
const double _shadowBlur = 2.5;
const double _shadowOpacity = 0.25;

/// The car is drawn on a grid of 24 like a material icon, at 0.6 logical pixels a unit,
/// its middle at the grid's 12, 12.5.
const double _carScale = 0.6;
const Point<double> _carMiddle = Point(12, 12.5);

// The car on its grid of 24, seen from the front: a cabin on a wider body, two wheels
// below it, and its windscreen and two lamps cut out of it. The cabin stands on the
// body's top, where its sides meet the body's straight edge; its corners and the
// windscreen's turn clockwise.
const List<Offset> _cabin = [Offset(7.5, 5), Offset(16.5, 5), Offset(18.75, 10.5), Offset(5.25, 10.5)];
const Rect _body = Rect.fromLTRB(3, 10.5, 21, 17.5);
const double _bodyRadius = 2;
const List<Offset> _windscreen = [Offset(8.5, 6.5), Offset(15.5, 6.5), Offset(17, 10), Offset(7, 10)];
const List<Offset> _lamps = [Offset(6.5, 14), Offset(17.5, 14)];
const double _lampRadius = 1.5;
const List<Rect> _wheels = [Rect.fromLTRB(4.5, 17, 7.5, 20), Rect.fromLTRB(16.5, 17, 19.5, 20)];
const double _wheelRadius = 0.8;

/// The colours of a vehicle of [type] in [colors]: [fill] for its badge and [car] for the
/// car on it, which keeps its contrast on the fill. A type that is not a vehicle has the
/// colours of a vehicle on plan.
({Color fill, Color car}) vehicleBadgeColors(RuviaMapMarkerType type, RuviaColors colors) => switch (type) {
  RuviaMapMarkerType.vehicle || RuviaMapMarkerType.vehicleWarning => (fill: colors.gold, car: colors.navy),
  RuviaMapMarkerType.vehicleAlert => (fill: colors.error, car: colors.onPrimary),
  _ => (fill: colors.primary, car: colors.onPrimary),
};

/// A vehicle's badge as a PNG for a map's `addImage`: a disc of [diameter] logical pixels
/// in [fill], outlined in [outline], on a soft shadow; [pointed], with a tip that points
/// up, to the north, which the map turns to the way the vehicle goes. The disc's centre
/// sits in the middle of a transparent square of [vehicleBadgeSquare] logical pixels,
/// drawn at [pixelRatio] pixels each.
///
/// Drawn by its distance to the shape, in pure Dart, like the route's arrow: a map takes
/// it while its style loads, also in tests, where the engine draws nothing.
Uint8List vehicleBadgePng({required Color fill, required Color outline, required double diameter, required bool pointed, required int pixelRatio}) {
  const middle = vehicleBadgeSquare / 2;
  final radius = diameter / 2;
  final side = (vehicleBadgeSquare * pixelRatio).round();
  final badge = image.Image(width: side, height: side, numChannels: 4);
  double distance(Point<double> point) => pointed ? _distanceToPointedDisc(point, radius) : point.magnitude - radius;
  for (var y = 0; y < side; y++) {
    for (var x = 0; x < side; x++) {
      final point = Point<double>((x + 0.5) / pixelRatio - middle, (y + 0.5) / pixelRatio - middle);
      final inside = -distance(point);
      final filled = _coverage(inside, pixelRatio);
      final outlined = _coverage(inside + _outline, pixelRatio) * (1 - filled);
      final shown = filled + outlined;
      final shade = _shadowAt(-distance(point - const Point(0, _shadowDrop)) + _outline) * (1 - shown);
      final alpha = shown + shade;
      if (alpha == 0) continue;
      badge.setPixelRgba(
        x,
        y,
        _channel(fill.r * filled + outline.r * outlined, alpha),
        _channel(fill.g * filled + outline.g * outlined, alpha),
        _channel(fill.b * filled + outline.b * outlined, alpha),
        (alpha * 255).round(),
      );
    }
  }
  return image.encodePng(badge);
}

/// A vehicle's car as a PNG for a map's `addImage`, seen from the front: its cabin and
/// body in [color] with its windscreen, lamps and the gap between its wheels left clear,
/// in the middle of a transparent square of [vehicleCarSquare] logical pixels, drawn at
/// [pixelRatio] pixels each. The map shows it upright on the badge, whichever way the
/// badge points.
Uint8List vehicleCarPng({required Color color, required int pixelRatio}) {
  const middle = vehicleCarSquare / 2;
  final side = (vehicleCarSquare * pixelRatio).round();
  final car = image.Image(width: side, height: side, numChannels: 4);
  for (var y = 0; y < side; y++) {
    for (var x = 0; x < side; x++) {
      final point = Point<double>(((x + 0.5) / pixelRatio - middle) / _carScale + _carMiddle.x, ((y + 0.5) / pixelRatio - middle) / _carScale + _carMiddle.y);
      final alpha = _coverage(-_distanceToCar(point) * _carScale, pixelRatio);
      if (alpha == 0) continue;
      car.setPixelRgba(x, y, (color.r * 255).round(), (color.g * 255).round(), (color.b * 255).round(), (alpha * 255).round());
    }
  }
  return image.encodePng(car);
}

/// A vehicle's badge as the map draws it, round, for a list or a legend beside a text: a
/// disc of [size] logical pixels in the fill of [type], ringed in the surface colour,
/// with the map's car on it.
class RuviaVehicleBadge extends StatelessWidget {
  final RuviaMapMarkerType type;
  final double size;

  const RuviaVehicleBadge({super.key, required this.type, required this.size});

  @override
  Widget build(BuildContext context) {
    final colors = RuviaColors.of(context);
    final (:fill, :car) = vehicleBadgeColors(type, colors);

    return Container(
      width: size,
      height: size,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: fill,
        shape: BoxShape.circle,
        boxShadow: [BoxShadow(color: colors.surface, spreadRadius: _outline)],
      ),
      child: CustomPaint(
        size: Size.square(size * _carShare),
        painter: _CarPainter(color: car),
      ),
    );
  }
}

/// The share of a badge's width its car's grid takes: 24 units at 0.6 a unit on the map's
/// badge of 24.
const double _carShare = 0.6;

/// The car of [vehicleCarPng], drawn as a path on a square of any size.
class _CarPainter extends CustomPainter {
  final Color color;

  const _CarPainter({required this.color});

  @override
  void paint(Canvas canvas, Size size) {
    final unit = size.width / 24;
    // Even-odd cuts the windscreen and the lamps, which lie within the cabin and the body,
    // out of them: a path's difference keeps them on the web. Cabin and body only touch.
    final car = Path()
      ..fillType = PathFillType.evenOdd
      ..addPolygon(_cabin, true)
      ..addRRect(RRect.fromRectAndRadius(_body, const Radius.circular(_bodyRadius)))
      ..addPolygon(_windscreen, true);
    for (final lamp in _lamps) {
      car.addOval(Rect.fromCircle(center: lamp, radius: _lampRadius));
    }
    final wheels = Path();
    for (final wheel in _wheels) {
      wheels.addRRect(RRect.fromRectAndRadius(wheel, const Radius.circular(_wheelRadius)));
    }
    // A unit of the grid to a unit of the square, the grid's middle, 12 and 12.5, at the square's.
    final toSquare = Float64List.fromList([unit, 0, 0, 0, 0, unit, 0, 0, 0, 0, 1, 0, 0, -unit * 0.5, 0, 1]);
    final paint = Paint()..color = color;
    canvas.drawPath(car.transform(toSquare), paint);
    canvas.drawPath(wheels.transform(toSquare), paint);
  }

  @override
  bool shouldRepaint(_CarPainter oldDelegate) => oldDelegate.color != color;
}

double _distanceToCar(Point<double> point) {
  final cabin = _distanceToConvexPolygon(point, _cabin);
  final body = _distanceToRoundedBox(point, _pointOf(_body.center), Point(_body.width / 2, _body.height / 2), _bodyRadius);
  final wheels = _wheels
      .map((wheel) => _distanceToRoundedBox(point, _pointOf(wheel.center), Point(wheel.width / 2, wheel.height / 2), _wheelRadius))
      .reduce(min);
  final windscreen = _distanceToConvexPolygon(point, _windscreen);
  final lamps = _lamps.map((lamp) => point.distanceTo(_pointOf(lamp)) - _lampRadius).reduce(min);
  return max(min(min(cabin, body), wheels), -min(windscreen, lamps));
}

Point<double> _pointOf(Offset offset) => Point(offset.dx, offset.dy);

// The distance to a convex polygon with sharp corners, as a path draws it, whose
// [corners] turn clockwise as the image runs, its y down: how far [point] lies outside
// the side it is furthest beyond, below zero within all of them.
double _distanceToConvexPolygon(Point<double> point, List<Offset> corners) {
  var furthest = double.negativeInfinity;
  for (var index = 0; index < corners.length; index++) {
    final from = corners[index];
    final along = corners[(index + 1) % corners.length] - from;
    final outward = Offset(along.dy, -along.dx) / along.distance;
    furthest = max(furthest, (point.x - from.dx) * outward.dx + (point.y - from.dy) * outward.dy);
  }
  return furthest;
}

double _distanceToRoundedBox(Point<double> point, Point<double> centre, Point<double> half, double radius) {
  final qx = (point.x - centre.x).abs() - half.x + radius;
  final qy = (point.y - centre.y).abs() - half.y + radius;
  return Point(max(qx, 0.0), max(qy, 0.0)).magnitude + min(max(qx, qy), 0.0) - radius;
}

// A disc of [radius] around the origin with a tip above it whose sides run on to the disc
// along its tangents, so the two join without a corner.
double _distanceToPointedDisc(Point<double> point, double radius) {
  final reach = radius + _tipLength;
  final tip = Point<double>(0, -reach);
  final angle = acos(radius / reach);
  final left = Point<double>(-radius * sin(angle), -radius * cos(angle));
  final right = Point<double>(radius * sin(angle), -radius * cos(angle));
  final toEdge = min(_distanceToSegment(point, left, tip), min(_distanceToSegment(point, tip, right), _distanceToSegment(point, right, left)));
  final triangle = _withinClockwiseTriangle(point, left, tip, right) ? -toEdge : toEdge;
  return min(point.magnitude - radius, triangle);
}

// Whether [point] lies within the triangle of [a], [b] and [c], which turn clockwise as
// the image runs, its y down: to the right of each of its sides.
bool _withinClockwiseTriangle(Point<double> point, Point<double> a, Point<double> b, Point<double> c) {
  double side(Point<double> from, Point<double> to) => (to.x - from.x) * (point.y - from.y) - (to.y - from.y) * (point.x - from.x);
  return side(a, b) >= 0 && side(b, c) >= 0 && side(c, a) >= 0;
}

double _distanceToSegment(Point<double> point, Point<double> from, Point<double> to) {
  final along = to - from;
  final share = ((point - from).x * along.x + (point - from).y * along.y) / (along.x * along.x + along.y * along.y);
  final nearest = from + along * share.clamp(0, 1).toDouble();
  return point.distanceTo(nearest);
}

// How much of a pixel a shape covers whose edge lies [inside] logical pixels beyond the
// pixel's centre: a pixel wide ramp, so its edges are smooth.
double _coverage(double inside, int pixelRatio) => (inside * pixelRatio + 0.5).clamp(0, 1).toDouble();

// The shadow's darkness [inside] logical pixels within the shape it falls from: at most
// where the shape is, fading out smoothly over the blur's width beyond its edge.
double _shadowAt(double inside) {
  final share = (1 + inside / _shadowBlur).clamp(0.0, 1.0);
  return _shadowOpacity * share * share * (3 - 2 * share);
}

// A colour channel of the badge's colours laid over the black of its shadow, not
// premultiplied, as PNG keeps it.
int _channel(double shown, double alpha) => (shown / alpha * 255).round();
