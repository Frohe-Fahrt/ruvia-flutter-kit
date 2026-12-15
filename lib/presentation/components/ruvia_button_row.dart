import "dart:math" as math;

import "package:flutter/foundation.dart";
import "package:flutter/rendering.dart";
import "package:flutter/widgets.dart";
import "package:ruvia_kit/config/ruvia_dimensions.dart";

/// Buttons side by side while each shows its label on one line there, sharing the
/// room left over equally; otherwise one under the other, each across the width.
/// Actions of equal weight, such as reporting a fault and raising an alarm, keep
/// their labels whole on a small phone and with large text.
///
/// The buttons are measured as they show now: one that loads is as wide as its
/// spinner. Without a bounded width the buttons sit side by side, each as wide as
/// its label needs.
class RuviaButtonRow extends MultiChildRenderObjectWidget {
  /// The gap between the buttons, across or down.
  final double spacing;

  const RuviaButtonRow({super.key, required super.children, this.spacing = RuviaSpacing.space2});

  @override
  RenderObject createRenderObject(BuildContext context) => _RenderButtonRow(spacing);

  @override
  void updateRenderObject(BuildContext context, RenderObject renderObject) => (renderObject as _RenderButtonRow).spacing = spacing;
}

class _ButtonRowParentData extends ContainerBoxParentData<RenderBox> {}

class _RenderButtonRow extends RenderBox
    with ContainerRenderObjectMixin<RenderBox, _ButtonRowParentData>, RenderBoxContainerDefaultsMixin<RenderBox, _ButtonRowParentData> {
  _RenderButtonRow(this._spacing);

  double _spacing;

  set spacing(double value) {
    if (value == _spacing) return;
    _spacing = value;
    markNeedsLayout();
  }

  @override
  void setupParentData(RenderBox child) {
    if (child.parentData is! _ButtonRowParentData) child.parentData = _ButtonRowParentData();
  }

  double get _gaps => _spacing * math.max(childCount - 1, 0);

  /// How wide each button is with its label on one line.
  List<double> _oneLineWidths() => [for (final child in getChildrenAsList()) child.getMaxIntrinsicWidth(double.infinity)];

  double _total(List<double> widths) => widths.fold(0, (total, width) => total + width);

  @override
  double computeMinIntrinsicWidth(double height) =>
      getChildrenAsList().fold(0, (widest, child) => math.max(widest, child.getMinIntrinsicWidth(double.infinity)));

  @override
  double computeMaxIntrinsicWidth(double height) => _total(_oneLineWidths()) + _gaps;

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

  /// Lays the buttons out in [constraints], or with [place] false only measures
  /// them, and answers the size they take together.
  Size _arrange(BoxConstraints constraints, {required bool place}) {
    if (childCount == 0) return constraints.smallest;

    final widths = _oneLineWidths();
    final width = constraints.hasBoundedWidth ? constraints.maxWidth : _total(widths) + _gaps;
    final room = width - _gaps - _total(widths);
    final sideBySide = room >= -precisionErrorTolerance;
    final extra = math.max(room, 0) / childCount;
    var offset = Offset.zero;
    var height = 0.0;

    for (final (index, child) in getChildrenAsList().indexed) {
      final childConstraints = BoxConstraints.tightFor(width: sideBySide ? widths[index] + extra : width);
      final childSize = place ? _layOut(child, childConstraints, offset) : child.getDryLayout(childConstraints);
      height = sideBySide ? math.max(height, childSize.height) : offset.dy + childSize.height;
      offset = sideBySide ? offset.translate(childSize.width + _spacing, 0) : offset.translate(0, childSize.height + _spacing);
    }

    return constraints.constrain(Size(width, height));
  }

  Size _layOut(RenderBox child, BoxConstraints constraints, Offset offset) {
    child.layout(constraints, parentUsesSize: true);
    (child.parentData! as _ButtonRowParentData).offset = offset;
    return child.size;
  }

  @override
  bool hitTestChildren(BoxHitTestResult result, {required Offset position}) => defaultHitTestChildren(result, position: position);

  @override
  void paint(PaintingContext context, Offset offset) => defaultPaint(context, offset);
}
