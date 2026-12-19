import "package:flutter/material.dart";
import "package:ruvia_kit/config/ruvia_colors.dart";

/// The kit's keyboard focus: a ring of 2 px in primary, 2 px off what holds the focus,
/// so a keyboard user sees where they are on every page, also on a control already
/// filled in a soft colour. It shows only while the keyboard moves the focus; a tap
/// hides it again.
///
/// The ring follows the focus of a widget in [child], such as a button's; with
/// [RuviaFocusRing.ofAncestor] it follows the focus of the nearest `Focus` above it, for
/// a child inside a control whose focus the kit does not hold, such as the icon of a
/// destination of a `NavigationBar`.
class RuviaFocusRing extends StatefulWidget {
  /// How far the ring's outer edge lies outside the child: 2 px of gap, then 2 px of ring.
  static const double outset = 4;

  /// The corners of [child]; the ring's are [outset] rounder.
  final BorderRadius borderRadius;
  final Widget child;
  final bool _followsAncestor;

  const RuviaFocusRing({super.key, required this.borderRadius, required this.child}) : _followsAncestor = false;

  const RuviaFocusRing.ofAncestor({super.key, required this.borderRadius, required this.child}) : _followsAncestor = true;

  /// The ring on a button's own edge, for the `side` of its style, while the keyboard
  /// focuses it; [otherwise] when it does not. The theme gives every `IconButton` this
  /// side, so an icon button whose style sets its own side passes it on as [otherwise].
  static WidgetStateBorderSide side(RuviaColors colors, {BorderSide otherwise = BorderSide.none}) {
    return WidgetStateBorderSide.resolveWith(
      (states) => states.contains(WidgetState.focused) && _keyboardMovesFocus ? BorderSide(color: colors.primary, width: 2) : otherwise,
    );
  }

  static bool get _keyboardMovesFocus => FocusManager.instance.highlightMode == FocusHighlightMode.traditional;

  @override
  State<RuviaFocusRing> createState() => _RuviaFocusRingState();
}

class _RuviaFocusRingState extends State<RuviaFocusRing> {
  bool _childFocused = false;

  @override
  void initState() {
    super.initState();
    FocusManager.instance.addHighlightModeListener(_onHighlightModeChanged);
  }

  @override
  void dispose() {
    FocusManager.instance.removeHighlightModeListener(_onHighlightModeChanged);
    super.dispose();
  }

  void _onHighlightModeChanged(FocusHighlightMode mode) => setState(() {});

  void _onChildFocusChanged(bool focused) => setState(() => _childFocused = focused);

  @override
  Widget build(BuildContext context) {
    final focused = widget._followsAncestor ? Focus.maybeOf(context)?.hasPrimaryFocus ?? false : _childFocused;
    final ringed = _Ringed(borderRadius: widget.borderRadius, showsRing: focused && RuviaFocusRing._keyboardMovesFocus, child: widget.child);

    if (widget._followsAncestor) return ringed;

    // Only listens: the child's own focus node takes the focus and the traversal stop.
    return Focus(canRequestFocus: false, skipTraversal: true, includeSemantics: false, onFocusChange: _onChildFocusChanged, child: ringed);
  }
}

class _Ringed extends StatelessWidget {
  final BorderRadius borderRadius;
  final bool showsRing;
  final Widget child;

  const _Ringed({required this.borderRadius, required this.showsRing, required this.child});

  @override
  Widget build(BuildContext context) {
    // passthrough: the child keeps the size it would have without the ring, such as a
    // button spanning the width inside a `SizedBox(width: double.infinity)`.
    return Stack(
      clipBehavior: Clip.none,
      fit: StackFit.passthrough,
      children: [
        child,
        if (showsRing)
          Positioned(
            left: -RuviaFocusRing.outset,
            top: -RuviaFocusRing.outset,
            right: -RuviaFocusRing.outset,
            bottom: -RuviaFocusRing.outset,
            child: IgnorePointer(
              child: DecoratedBox(
                key: const Key("ruviaFocusRing"),
                decoration: BoxDecoration(
                  border: Border.all(color: RuviaColors.of(context).primary, width: 2),
                  borderRadius: borderRadius + BorderRadius.circular(RuviaFocusRing.outset),
                ),
              ),
            ),
          ),
      ],
    );
  }
}
