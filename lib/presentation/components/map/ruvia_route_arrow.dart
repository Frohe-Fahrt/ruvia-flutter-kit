import "dart:math";
import "dart:typed_data";
import "dart:ui";

import "package:image/image.dart" as image;

/// The side of the square the arrow fills, in logical pixels.
const double routeArrowSize = 18;

/// The arrowhead's height across the line, the length of its arms from the tip along the
/// line, the width of its stroke, and of the outline around the stroke, in logical pixels.
const double _height = 11;
const double _depth = 2.75;
const double _stroke = 3;
const double _outline = 3;

/// A route's arrow as a PNG for a map's `addImage`: a chevron in [fill] that points right,
/// along the line it sits on, outlined in [outline], with round ends and corner, on a
/// transparent square of [routeArrowSize] logical pixels drawn at [pixelRatio] pixels each.
///
/// Drawn by its distance to the chevron, in pure Dart: a map takes it while its style
/// loads, also in tests, where the engine draws nothing.
Uint8List routeArrowPng({required Color fill, required Color outline, required int pixelRatio}) {
  const middle = routeArrowSize / 2;
  const top = Point<double>(middle - _depth, middle - _height / 2);
  const tip = Point<double>(middle + _depth, middle);
  const bottom = Point<double>(middle - _depth, middle + _height / 2);
  final side = (routeArrowSize * pixelRatio).round();
  final arrow = image.Image(width: side, height: side, numChannels: 4);
  for (var y = 0; y < side; y++) {
    for (var x = 0; x < side; x++) {
      final point = Point<double>((x + 0.5) / pixelRatio, (y + 0.5) / pixelRatio);
      final distance = min(_distanceToSegment(point, top, tip), _distanceToSegment(point, tip, bottom));
      final stroke = _coverage(_stroke / 2 - distance, pixelRatio);
      final outlined = _coverage(_stroke / 2 + _outline - distance, pixelRatio) * (1 - stroke);
      final alpha = stroke + outlined;
      if (alpha == 0) continue;
      arrow.setPixelRgba(
        x,
        y,
        _channel(fill.r, outline.r, stroke, outlined, alpha),
        _channel(fill.g, outline.g, stroke, outlined, alpha),
        _channel(fill.b, outline.b, stroke, outlined, alpha),
        (alpha * 255).round(),
      );
    }
  }
  return image.encodePng(arrow);
}

// How much of a pixel a shape covers whose edge lies [inside] logical pixels beyond the
// pixel's centre: a pixel wide ramp, so its edges are smooth.
double _coverage(double inside, int pixelRatio) => (inside * pixelRatio + 0.5).clamp(0, 1).toDouble();

// A colour channel of the stroke laid over the outline, not premultiplied, as PNG keeps it.
int _channel(double fill, double outline, double stroke, double outlined, double alpha) => ((fill * stroke + outline * outlined) / alpha * 255).round();

double _distanceToSegment(Point<double> point, Point<double> from, Point<double> to) {
  final along = to - from;
  final share = ((point - from).x * along.x + (point - from).y * along.y) / (along.x * along.x + along.y * along.y);
  final nearest = from + along * share.clamp(0, 1).toDouble();
  return point.distanceTo(nearest);
}
