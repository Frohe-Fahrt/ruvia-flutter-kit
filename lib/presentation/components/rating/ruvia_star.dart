import "package:flutter/material.dart";
import "package:ruvia_kit/config/ruvia_colors.dart";

/// How a [RuviaStar] is drawn.
enum RuviaStarKind {
  /// A star given: filled in the star colour.
  filled,

  /// A star not given: a grey outline.
  empty,

  /// A star standing for stars, such as beside a count of ratings: an outline in the
  /// star colour.
  outlined,
}

/// One five-pointed star of a rating, [size] wide and high. It is drawn only: a screen
/// reader hears the stars from the widget that holds them.
class RuviaStar extends StatelessWidget {
  final RuviaStarKind kind;
  final double size;

  const RuviaStar({super.key, required this.kind, this.size = 18});

  @override
  Widget build(BuildContext context) {
    final colors = RuviaColors.of(context);
    final (fill, outline) = switch (kind) {
      RuviaStarKind.filled => (colors.star, colors.star),
      RuviaStarKind.empty => (null, colors.lineStrong),
      RuviaStarKind.outlined => (null, colors.star),
    };

    return ExcludeSemantics(
      child: CustomPaint(
        size: Size.square(size),
        painter: StarPainter(fill: fill, outline: outline),
      ),
    );
  }
}

/// Paints the star of the RUVIA design, drawn on a grid of 24, filled with [fill] when
/// given and outlined with [outline].
class StarPainter extends CustomPainter {
  final Color? fill;
  final Color outline;

  const StarPainter({required this.fill, required this.outline});

  static const List<Offset> _points = [
    Offset(12, 3.5),
    Offset(14.6, 8.9),
    Offset(20.5, 9.7),
    Offset(16.2, 13.8),
    Offset(17.2, 19.7),
    Offset(12, 16.9),
    Offset(6.8, 19.7),
    Offset(7.8, 13.8),
    Offset(3.5, 9.7),
    Offset(9.4, 8.9),
  ];

  @override
  void paint(Canvas canvas, Size size) {
    final scale = size.width / 24;
    final path = Path()..addPolygon([for (final point in _points) point * scale], true);
    final fill = this.fill;

    if (fill != null) canvas.drawPath(path, Paint()..color = fill);
    canvas.drawPath(
      path,
      Paint()
        ..color = outline
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.4 * scale
        ..strokeJoin = StrokeJoin.round,
    );
  }

  @override
  bool shouldRepaint(StarPainter oldDelegate) => oldDelegate.fill != fill || oldDelegate.outline != outline;
}
