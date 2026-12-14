import "package:flutter/material.dart";
import "package:ruvia_kit/config/ruvia_colors.dart";
import "package:ruvia_kit/config/ruvia_dimensions.dart";
import "package:ruvia_kit/logic/models/enums/stop_place_kind.dart";

/// The sign of a stop place, as `RuviaAreaMap` marks it: a disc in the stop colour with an
/// H for a stop, a ring in the stop colour around the surface for a virtual stop. It is
/// [size] wide and high, and says nothing to a screen reader: the text beside it names
/// the kind.
class RuviaStopPlaceSign extends StatelessWidget {
  final StopPlaceKind kind;
  final double size;

  const RuviaStopPlaceSign({super.key, required this.kind, this.size = RuviaSize.iconSmall + 2});

  @override
  Widget build(BuildContext context) {
    final colors = RuviaColors.of(context);

    return ExcludeSemantics(
      child: SizedBox.square(
        dimension: size,
        child: CustomPaint(
          painter: _SignPainter(virtual: kind == StopPlaceKind.virtualStop, stop: colors.stop, onStop: colors.onStop, surface: colors.surface),
        ),
      ),
    );
  }
}

class _SignPainter extends CustomPainter {
  final bool virtual;
  final Color stop;
  final Color onStop;
  final Color surface;

  const _SignPainter({required this.virtual, required this.stop, required this.onStop, required this.surface});

  @override
  void paint(Canvas canvas, Size size) {
    // Drawn on a grid of 24 by 24, as the design draws it.
    final unit = size.shortestSide / 24;
    final centre = size.center(Offset.zero);
    if (virtual) {
      canvas.drawCircle(centre, 8 * unit, Paint()..color = surface);
      canvas.drawCircle(
        centre,
        8 * unit,
        Paint()
          ..color = stop
          ..style = PaintingStyle.stroke
          ..strokeWidth = 3 * unit,
      );
      return;
    }
    canvas.drawCircle(centre, 10.5 * unit, Paint()..color = stop);
    final letter = Paint()
      ..color = onStop
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.4 * unit
      ..strokeCap = StrokeCap.round;
    canvas.drawLine(Offset(8.5 * unit, 7 * unit), Offset(8.5 * unit, 17 * unit), letter);
    canvas.drawLine(Offset(15.5 * unit, 7 * unit), Offset(15.5 * unit, 17 * unit), letter);
    canvas.drawLine(Offset(8.5 * unit, 12 * unit), Offset(15.5 * unit, 12 * unit), letter);
  }

  @override
  bool shouldRepaint(_SignPainter oldDelegate) {
    return virtual != oldDelegate.virtual || stop != oldDelegate.stop || onStop != oldDelegate.onStop || surface != oldDelegate.surface;
  }
}
