import "dart:math";
import "dart:typed_data";

import "package:flutter/material.dart";
import "package:image/image.dart" as image;
import "package:ruvia_kit/config/ruvia_colors.dart";
import "package:ruvia_kit/presentation/components/map/ruvia_map_area.dart";

/// The side of the square a vehicle's badge is drawn on, in logical pixels: room around
/// the disc's centre, in its middle, for the tip, the outline and the shadow.
const double vehicleBadgeSquare = 48;

/// The side of the square a vehicle's bus is drawn on, in the middle of its badge.
const double vehicleBusSquare = 16;

/// How far a badge's tip reaches beyond its disc, and the width of the outline around
/// both, in logical pixels.
const double _tipLength = 6;
const double _outline = 2;

/// The shadow below a badge: how far down it falls, how wide it fades out, and how dark
/// it is at most.
const double _shadowDrop = 1;
const double _shadowBlur = 2.5;
const double _shadowOpacity = 0.25;

/// The bus is drawn on a grid of 24 like the material icon of a bus, at 0.6 logical
/// pixels a unit, its middle at the grid's 12, 11.5.
const double _busScale = 0.6;
const Point<double> _busMiddle = Point(12, 11.5);

/// The colours of a vehicle of [type] in [colors]: [fill] for its badge and [bus] for the
/// bus on it, which keeps its contrast on the fill. A type that is not a vehicle has the
/// colours of a vehicle on plan.
({Color fill, Color bus}) vehicleBadgeColors(RuviaMapMarkerType type, RuviaColors colors) => switch (type) {
  RuviaMapMarkerType.vehicle || RuviaMapMarkerType.vehicleWarning => (fill: colors.gold, bus: colors.navy),
  RuviaMapMarkerType.vehicleAlert => (fill: colors.error, bus: colors.onPrimary),
  _ => (fill: colors.primary, bus: colors.onPrimary),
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

/// A vehicle's bus as a PNG for a map's `addImage`, seen from the front: its body in
/// [color] with its windscreen, lamps and the gap between its wheels left clear, in the
/// middle of a transparent square of [vehicleBusSquare] logical pixels, drawn at
/// [pixelRatio] pixels each. The map shows it upright on the badge, whichever way the
/// badge points.
Uint8List vehicleBusPng({required Color color, required int pixelRatio}) {
  const middle = vehicleBusSquare / 2;
  final side = (vehicleBusSquare * pixelRatio).round();
  final bus = image.Image(width: side, height: side, numChannels: 4);
  for (var y = 0; y < side; y++) {
    for (var x = 0; x < side; x++) {
      final point = Point<double>(((x + 0.5) / pixelRatio - middle) / _busScale + _busMiddle.x, ((y + 0.5) / pixelRatio - middle) / _busScale + _busMiddle.y);
      final alpha = _coverage(-_distanceToBus(point) * _busScale, pixelRatio);
      if (alpha == 0) continue;
      bus.setPixelRgba(x, y, (color.r * 255).round(), (color.g * 255).round(), (color.b * 255).round(), (alpha * 255).round());
    }
  }
  return image.encodePng(bus);
}

/// A vehicle's badge as the map draws it, round, for a list or a legend beside a text: a
/// disc of [size] logical pixels in the fill of [type], ringed in the surface colour,
/// with the map's bus on it.
class RuviaVehicleBadge extends StatelessWidget {
  final RuviaMapMarkerType type;
  final double size;

  const RuviaVehicleBadge({super.key, required this.type, required this.size});

  @override
  Widget build(BuildContext context) {
    final colors = RuviaColors.of(context);
    final (:fill, :bus) = vehicleBadgeColors(type, colors);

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
        size: Size.square(size * _busShare),
        painter: _BusPainter(color: bus),
      ),
    );
  }
}

/// The share of a badge's width its bus takes: 24 units of the grid at 0.6 a unit on the
/// map's badge of 24.
const double _busShare = 0.6;

/// The bus of [vehicleBusPng], drawn as a path on a square of any size.
class _BusPainter extends CustomPainter {
  final Color color;

  const _BusPainter({required this.color});

  @override
  void paint(Canvas canvas, Size size) {
    final unit = size.width / 24;
    // Even-odd cuts the windscreen and the lamps, which lie within the body, out of it: a
    // path's difference keeps them on the web.
    final body = Path()
      ..fillType = PathFillType.evenOdd
      ..addRRect(RRect.fromLTRBR(4, 2, 20, 19, const Radius.circular(3)))
      ..addRRect(RRect.fromLTRBR(6, 6, 18, 11, const Radius.circular(0.8)))
      ..addOval(Rect.fromCircle(center: const Offset(7.5, 15.5), radius: 1.5))
      ..addOval(Rect.fromCircle(center: const Offset(16.5, 15.5), radius: 1.5));
    final wheels = Path()
      ..addRRect(RRect.fromLTRBR(5, 18, 8, 21, const Radius.circular(0.8)))
      ..addRRect(RRect.fromLTRBR(16, 18, 19, 21, const Radius.circular(0.8)));
    // A unit of the grid to a unit of the square, the grid's middle, 12 and 11.5, at the square's.
    final toSquare = Float64List.fromList([unit, 0, 0, 0, 0, unit, 0, 0, 0, 0, 1, 0, 0, unit * 0.5, 0, 1]);
    final paint = Paint()..color = color;
    canvas.drawPath(body.transform(toSquare), paint);
    canvas.drawPath(wheels.transform(toSquare), paint);
  }

  @override
  bool shouldRepaint(_BusPainter oldDelegate) => oldDelegate.color != color;
}

// The bus of the material icon on its grid of 24: a body with a round roof, two wheels
// below it, and the windscreen and two lamps cut out of it.
double _distanceToBus(Point<double> point) {
  final body = _distanceToRoundedBox(point, const Point(12, 10.5), const Point(8, 8.5), 3);
  final leftWheel = _distanceToRoundedBox(point, const Point(6.5, 19.5), const Point(1.5, 1.5), 0.8);
  final rightWheel = _distanceToRoundedBox(point, const Point(17.5, 19.5), const Point(1.5, 1.5), 0.8);
  final windscreen = _distanceToRoundedBox(point, const Point(12, 8.5), const Point(6, 2.5), 0.8);
  final leftLamp = point.distanceTo(const Point(7.5, 15.5)) - 1.5;
  final rightLamp = point.distanceTo(const Point(16.5, 15.5)) - 1.5;
  return max(min(body, min(leftWheel, rightWheel)), -min(windscreen, min(leftLamp, rightLamp)));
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
