import "dart:math" as math;

import "package:flutter/foundation.dart";
import "package:flutter/rendering.dart";
import "package:flutter/widgets.dart";
import "package:ruvia_kit/config/ruvia_dimensions.dart";

/// [leading] and [trailing] side by side while every word of [leading] fits beside
/// the whole of [trailing]: [trailing] as wide as it needs, [leading] across the rest,
/// the two centred on each other. Otherwise [trailing] goes below [leading], which
/// spans the width, and [belowAlignment] places it there. A line with its button, or
/// a day with its state, keeps every word whole with large text, where a `Row` would
/// run over the edge and a `Wrap` would move the button below a line that wraps.
///
/// Every word fits while the minimum intrinsic width of [leading], for a text its
/// widest word, and the maximum intrinsic width of [trailing] fit the width with
/// [spacing] between them. Without a bounded width the two sit side by side.
class RuviaBesideOrBelow extends MultiChildRenderObjectWidget {
  /// The gap between the two, across or down.
  final double spacing;

  /// Where [trailing] sits below [leading]: at the start, at the end, in the centre,
  /// or across the width when stretched.
  final CrossAxisAlignment belowAlignment;

  RuviaBesideOrBelow({
    super.key,
    required Widget leading,
    required Widget trailing,
    this.spacing = RuviaSpacing.space2,
    this.belowAlignment = CrossAxisAlignment.start,
  }) : assert(belowAlignment != CrossAxisAlignment.baseline, "below, the trailing child sits by its width, not by a baseline"),
       super(children: [leading, trailing]);

  @override
  RenderObject createRenderObject(BuildContext context) => _RenderBesideOrBelow(spacing, belowAlignment, Directionality.of(context));

  @override
  void updateRenderObject(BuildContext context, RenderObject renderObject) => (renderObject as _RenderBesideOrBelow)
    ..spacing = spacing
    ..belowAlignment = belowAlignment
    ..textDirection = Directionality.of(context);
}

class _BesideOrBelowParentData extends ContainerBoxParentData<RenderBox> {}

class _RenderBesideOrBelow extends RenderBox
    with ContainerRenderObjectMixin<RenderBox, _BesideOrBelowParentData>, RenderBoxContainerDefaultsMixin<RenderBox, _BesideOrBelowParentData> {
  _RenderBesideOrBelow(this._spacing, this._belowAlignment, this._textDirection);

  double _spacing;
  CrossAxisAlignment _belowAlignment;
  TextDirection _textDirection;

  set spacing(double value) {
    if (value == _spacing) return;
    _spacing = value;
    markNeedsLayout();
  }

  set belowAlignment(CrossAxisAlignment value) {
    if (value == _belowAlignment) return;
    _belowAlignment = value;
    markNeedsLayout();
  }

  set textDirection(TextDirection value) {
    if (value == _textDirection) return;
    _textDirection = value;
    markNeedsLayout();
  }

  RenderBox get _leading => firstChild!;
  RenderBox get _trailing => lastChild!;

  @override
  void setupParentData(RenderBox child) {
    if (child.parentData is! _BesideOrBelowParentData) child.parentData = _BesideOrBelowParentData();
  }

  double get _besideWidth => _leading.getMaxIntrinsicWidth(double.infinity) + _spacing + _trailing.getMaxIntrinsicWidth(double.infinity);

  bool _fitsBeside(double width) =>
      _leading.getMinIntrinsicWidth(double.infinity) + _spacing + _trailing.getMaxIntrinsicWidth(double.infinity) <= width + precisionErrorTolerance;

  @override
  double computeMinIntrinsicWidth(double height) => math.max(_leading.getMinIntrinsicWidth(double.infinity), _trailing.getMinIntrinsicWidth(double.infinity));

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

  /// Lays the two out in [constraints], or with [place] false only measures them, and
  /// answers the size they take together.
  Size _arrange(BoxConstraints constraints, {required bool place}) {
    final width = constraints.hasBoundedWidth ? constraints.maxWidth : _besideWidth;
    return _fitsBeside(width) ? _beside(constraints, width, place: place) : _below(constraints, width, place: place);
  }

  Size _beside(BoxConstraints constraints, double width, {required bool place}) {
    final trailing = _measure(_trailing, BoxConstraints(maxWidth: width), place: place);
    final leadingWidth = math.max(0.0, width - _spacing - trailing.width);
    final leading = _measure(_leading, BoxConstraints.tightFor(width: leadingWidth), place: place);
    final height = math.max(leading.height, trailing.height);
    if (place) {
      _put(_leading, leading, start: 0, top: (height - leading.height) / 2, width: width);
      _put(_trailing, trailing, start: width - trailing.width, top: (height - trailing.height) / 2, width: width);
    }
    return constraints.constrain(Size(width, height));
  }

  Size _below(BoxConstraints constraints, double width, {required bool place}) {
    final stretched = _belowAlignment == CrossAxisAlignment.stretch;
    final leading = _measure(_leading, BoxConstraints.tightFor(width: width), place: place);
    final trailing = _measure(
      _trailing,
      stretched ? BoxConstraints.tightFor(width: width) : BoxConstraints(maxWidth: width),
      place: place,
    );
    if (place) {
      final start = switch (_belowAlignment) {
        CrossAxisAlignment.end => width - trailing.width,
        CrossAxisAlignment.center => (width - trailing.width) / 2,
        CrossAxisAlignment.start || CrossAxisAlignment.stretch || CrossAxisAlignment.baseline => 0.0,
      };
      _put(_leading, leading, start: 0, top: 0, width: width);
      _put(_trailing, trailing, start: start, top: leading.height + _spacing, width: width);
    }
    return constraints.constrain(Size(width, leading.height + _spacing + trailing.height));
  }

  Size _measure(RenderBox child, BoxConstraints constraints, {required bool place}) {
    if (!place) return child.getDryLayout(constraints);
    child.layout(constraints, parentUsesSize: true);
    return child.size;
  }

  /// Places [child] [start] from the start edge of [width], the right one in a
  /// right-to-left text.
  void _put(RenderBox child, Size childSize, {required double start, required double top, required double width}) {
    final left = _textDirection == TextDirection.rtl ? width - start - childSize.width : start;
    (child.parentData! as _BesideOrBelowParentData).offset = Offset(left, top);
  }

  @override
  bool hitTestChildren(BoxHitTestResult result, {required Offset position}) => defaultHitTestChildren(result, position: position);

  @override
  void paint(PaintingContext context, Offset offset) => defaultPaint(context, offset);
}
