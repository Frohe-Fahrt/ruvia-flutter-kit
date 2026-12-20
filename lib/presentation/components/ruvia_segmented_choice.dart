import "dart:math" as math;

import "package:flutter/material.dart";
import "package:flutter/foundation.dart";
import "package:flutter/rendering.dart";
import "package:ruvia_kit/config/ruvia_colors.dart";
import "package:ruvia_kit/config/ruvia_dimensions.dart";
import "package:ruvia_kit/config/ruvia_fonts.dart";
import "package:ruvia_kit/presentation/components/ruvia_focus_ring.dart";

/// One choice of a [RuviaSegmentedChoice]: its value, its label and the key of its
/// segment.
class RuviaSegmentedChoiceOption<T> {
  final T value;
  final String label;
  final Key? key;

  const RuviaSegmentedChoiceOption({required this.value, required this.label, this.key});
}

/// A choice of one of a few [options], side by side on a track, the chosen one raised.
/// Where a label no longer fits beside the others, as four times of a booking on a phone
/// or text at 200 %, the options go in rows of fewer, as even as they can be, down to one
/// below the other, each across the track, and every label shows whole (WCAG 1.4.4).
class RuviaSegmentedChoice<T> extends StatelessWidget {
  /// What the choice is about, for a screen reader.
  final String label;
  final List<RuviaSegmentedChoiceOption<T>> options;
  final T selected;
  final Function(T) onChanged;
  final bool enabled;

  const RuviaSegmentedChoice({super.key, required this.label, required this.options, required this.selected, required this.onChanged, this.enabled = true});

  @override
  Widget build(BuildContext context) {
    final colors = RuviaColors.of(context);

    return Semantics(
      label: label,
      container: true,
      child: Container(
        padding: const EdgeInsets.all(RuviaSpacing.space1),
        decoration: BoxDecoration(color: colors.track, borderRadius: BorderRadius.circular(RuviaRadius.md)),
        child: _Segments(
          widest: _widest(context),
          children: [
            for (final option in options)
              _Segment(
                key: option.key,
                label: option.label,
                selected: option.value == selected,
                onPressed: enabled && option.value != selected ? () => onChanged(option.value) : null,
              ),
          ],
        ),
      ),
    );
  }

  // The width the widest label needs on one line, with the room at its sides, measured
  // as it shows chosen: the wider of its two weights.
  double _widest(BuildContext context) {
    final style = _Segment.style(context, selected: true);
    final textScaler = MediaQuery.textScalerOf(context);
    final textDirection = Directionality.of(context);
    var widest = 0.0;
    for (final option in options) {
      final painter = TextPainter(
        text: TextSpan(text: option.label, style: style),
        textDirection: textDirection,
        textScaler: textScaler,
        maxLines: 1,
      )..layout();
      widest = math.max(widest, painter.width);
      painter.dispose();
    }

    return widest + _Segment.padding * 2;
  }
}

/// The segments in rows, each with an equal share of its row's width: as many to a row
/// as the widest fits its share, in rows as even as they can be, so that four that do not
/// fit side by side go two and two, not three and one. Unlike a
/// `LayoutBuilder`, it answers its intrinsic sizes, which a page that fills the screen
/// asks of what it holds.
class _Segments extends MultiChildRenderObjectWidget {
  final double widest;

  const _Segments({required this.widest, required super.children});

  @override
  RenderObject createRenderObject(BuildContext context) => _RenderSegments(widest, Directionality.of(context));

  @override
  void updateRenderObject(BuildContext context, RenderObject renderObject) => (renderObject as _RenderSegments)
    ..widest = widest
    ..textDirection = Directionality.of(context);
}

class _SegmentsParentData extends ContainerBoxParentData<RenderBox> {}

class _RenderSegments extends RenderBox
    with ContainerRenderObjectMixin<RenderBox, _SegmentsParentData>, RenderBoxContainerDefaultsMixin<RenderBox, _SegmentsParentData> {
  static const double _spacing = RuviaSpacing.space1;

  _RenderSegments(this._widest, this._textDirection);

  double _widest;
  TextDirection _textDirection;

  set widest(double value) {
    if (value == _widest) return;
    _widest = value;
    markNeedsLayout();
  }

  set textDirection(TextDirection value) {
    if (value == _textDirection) return;
    _textDirection = value;
    markNeedsLayout();
  }

  @override
  void setupParentData(RenderBox child) {
    if (child.parentData is! _SegmentsParentData) child.parentData = _SegmentsParentData();
  }

  double get _besideWidth => _widest * childCount + _spacing * (childCount - 1);

  double _share(double width, int perRow) => (width - _spacing * (perRow - 1)) / perRow;

  bool _fits(double width, int perRow) => _widest <= _share(width, perRow) + precisionErrorTolerance;

  // As many to a row as fit, then as even as the rows they need can hold them.
  int _perRow(double width) {
    var fitting = childCount;
    while (fitting > 1 && !_fits(width, fitting)) {
      fitting--;
    }
    final rows = (childCount / fitting).ceil();
    return (childCount / rows).ceil();
  }

  @override
  double computeMinIntrinsicWidth(double height) =>
      getChildrenAsList().fold(0.0, (widest, child) => math.max(widest, child.getMinIntrinsicWidth(double.infinity)));

  @override
  double computeMaxIntrinsicWidth(double height) => _besideWidth;

  @override
  double computeMinIntrinsicHeight(double width) => _arrange(BoxConstraints(maxWidth: width), place: false).height;

  @override
  double computeMaxIntrinsicHeight(double width) => _arrange(BoxConstraints(maxWidth: width), place: false).height;

  @override
  Size computeDryLayout(covariant BoxConstraints constraints) => _arrange(constraints, place: false);

  @override
  void performLayout() {
    size = _arrange(constraints, place: true);
  }

  /// Lays the segments out in [constraints], or with [place] false only measures them,
  /// and answers the size they take together.
  Size _arrange(BoxConstraints constraints, {required bool place}) {
    final width = constraints.hasBoundedWidth ? constraints.maxWidth : _besideWidth;
    if (childCount == 0) return constraints.constrain(Size(width, 0));

    final children = getChildrenAsList();
    final perRow = _perRow(width);
    var top = 0.0;
    for (var first = 0; first < children.length; first += perRow) {
      if (first > 0) top += _spacing;
      top += _row(children.sublist(first, math.min(first + perRow, children.length)), width: width, top: top, place: place);
    }
    return constraints.constrain(Size(width, top));
  }

  // One row, each segment with its share of the width; answers the row's height.
  double _row(List<RenderBox> row, {required double width, required double top, required bool place}) {
    final share = _share(width, row.length);
    final childConstraints = BoxConstraints.tightFor(width: share);
    var height = 0.0;
    for (final (index, child) in row.indexed) {
      if (place) {
        child.layout(childConstraints, parentUsesSize: true);
        _put(child, start: index * (share + _spacing), top: top, childWidth: share, width: width);
      }
      height = math.max(height, place ? child.size.height : child.getDryLayout(childConstraints).height);
    }
    return height;
  }

  /// Places [child] [start] from the start edge of [width], the right one in a
  /// right-to-left text.
  void _put(RenderBox child, {required double start, required double top, required double childWidth, required double width}) {
    final left = _textDirection == TextDirection.rtl ? width - start - childWidth : start;
    (child.parentData! as _SegmentsParentData).offset = Offset(left, top);
  }

  @override
  bool hitTestChildren(BoxHitTestResult result, {required Offset position}) => defaultHitTestChildren(result, position: position);

  @override
  void paint(PaintingContext context, Offset offset) => defaultPaint(context, offset);
}

class _Segment extends StatelessWidget {
  final String label;
  final bool selected;
  final Function()? onPressed;

  const _Segment({super.key, required this.label, required this.selected, required this.onPressed});

  /// The room at each side of a label.
  static const double padding = RuviaSpacing.space2;

  /// The label's style, in the weight and colour of a segment chosen or not.
  static TextStyle? style(BuildContext context, {required bool selected}) {
    final colors = RuviaColors.of(context);

    return Theme.of(context).textTheme.labelLarge
        ?.copyWith(fontFamily: selected ? RuviaFonts.semiBold : RuviaFonts.medium, color: selected ? colors.ink : colors.inkMuted);
  }

  @override
  Widget build(BuildContext context) {
    final colors = RuviaColors.of(context);

    return Semantics(
      button: true,
      selected: selected,
      inMutuallyExclusiveGroup: true,
      child: RuviaFocusRing(
        borderRadius: BorderRadius.circular(RuviaRadius.sm),
        child: DecoratedBox(
          decoration: BoxDecoration(
            color: selected ? colors.surface : null,
            borderRadius: BorderRadius.circular(RuviaRadius.sm),
            boxShadow: selected ? colors.shadowCard : null,
          ),
          child: Material(
            type: MaterialType.transparency,
            child: InkWell(
              onTap: onPressed,
              borderRadius: BorderRadius.circular(RuviaRadius.sm),
              // At least the small control's height, higher where a label wraps.
              child: ConstrainedBox(
                constraints: const BoxConstraints(minHeight: RuviaSize.controlSmall),
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: padding),
                  child: Align(
                    child: Text(
                      label,
                      style: style(context, selected: selected),
                      textAlign: TextAlign.center,
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
