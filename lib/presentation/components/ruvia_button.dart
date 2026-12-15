import "package:flutter/material.dart";
import "package:ruvia_kit/config/ruvia_colors.dart";
import "package:ruvia_kit/config/ruvia_dimensions.dart";
import "package:ruvia_kit/presentation/components/spinner.dart";

enum RuviaButtonType { primary, secondary, ghost, danger, emergency }

/// A button labelled with a short verb. One primary button per view; in the apps it
/// spans the width at the bottom, inside a `SizedBox(width: double.infinity)`.
///
/// 48 high in the apps, 40 when [small] (the portal, used with a mouse). A keyboard
/// focus draws a 2 px ring in primary, 2 px off the button.
class RuviaButton extends StatefulWidget {
  final RuviaButtonType type;
  final String label;
  final VoidCallback? onPressed;
  final IconData? icon;
  final bool loading;
  final bool small;

  /// The main action of a view, in primary.
  const RuviaButton.primary({super.key, required this.label, required this.onPressed, this.icon, this.loading = false, this.small = false})
    : type = RuviaButtonType.primary;

  /// A side path, such as calling the driver: outlined in line-strong.
  const RuviaButton.secondary({super.key, required this.label, required this.onPressed, this.icon, this.loading = false, this.small = false})
    : type = RuviaButtonType.secondary;

  /// A quiet way out, such as "Later" or "Cancel": text only.
  const RuviaButton.ghost({super.key, required this.label, required this.onPressed, this.icon, this.loading = false, this.small = false})
    : type = RuviaButtonType.ghost;

  /// A destructive action, followed by a confirmation: text in error-text.
  const RuviaButton.danger({super.key, required this.label, required this.onPressed, this.icon, this.loading = false, this.small = false})
    : type = RuviaButtonType.danger;

  /// A call for help, such as raising an alarm: filled in error-text, so it stands
  /// out on any page.
  const RuviaButton.emergency({super.key, required this.label, required this.onPressed, this.icon, this.loading = false, this.small = false})
    : type = RuviaButtonType.emergency;

  @override
  State<RuviaButton> createState() => _RuviaButtonState();
}

class _RuviaButtonState extends State<RuviaButton> {
  bool _focused = false;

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

  // The ring shows only while the keyboard moves the focus; a tap hides it again.
  void _onHighlightModeChanged(FocusHighlightMode mode) {
    if (_focused) setState(() {});
  }

  void _onFocusChanged(bool focused) => setState(() => _focused = focused);

  static void _ignoreWhileLoading() {}

  @override
  Widget build(BuildContext context) {
    final colors = RuviaColors.of(context);
    final (background, foreground, border) = _colors(colors);
    final showsFocusRing = _focused && FocusManager.instance.highlightMode == FocusHighlightMode.traditional;

    final button = TextButton(
      onFocusChange: _onFocusChanged,
      onPressed: widget.onPressed == null ? null : (widget.loading ? _ignoreWhileLoading : widget.onPressed),
      style: ButtonStyle(
        minimumSize: WidgetStatePropertyAll(Size(0, widget.small ? RuviaSize.controlSmall : RuviaSize.control)),
        padding: WidgetStatePropertyAll(EdgeInsets.symmetric(horizontal: widget.small ? RuviaSpacing.space4 : RuviaSpacing.space5)),
        tapTargetSize: widget.small ? MaterialTapTargetSize.shrinkWrap : MaterialTapTargetSize.padded,
        shape: const WidgetStatePropertyAll(RoundedRectangleBorder(borderRadius: BorderRadius.all(Radius.circular(RuviaRadius.md)))),
        textStyle: WidgetStatePropertyAll(Theme.of(context).textTheme.labelLarge),
        backgroundColor: WidgetStateProperty.resolveWith((states) => states.contains(WidgetState.disabled) ? colors.track : background),
        foregroundColor: WidgetStateProperty.resolveWith((states) => states.contains(WidgetState.disabled) ? colors.inkMuted : foreground),
        iconColor: WidgetStateProperty.resolveWith((states) => states.contains(WidgetState.disabled) ? colors.inkMuted : foreground),
        overlayColor: WidgetStateProperty.resolveWith(
          (states) => states.contains(WidgetState.pressed) || states.contains(WidgetState.hovered) ? foreground.withValues(alpha: 0.08) : null,
        ),
        side: WidgetStateProperty.resolveWith(
          (states) => border == null || states.contains(WidgetState.disabled) ? BorderSide.none : BorderSide(color: border),
        ),
      ),
      child: widget.loading
          ? Semantics(
              label: widget.label,
              child: Spinner.button(color: foreground),
            )
          : _label(),
    );

    // passthrough: inside a `SizedBox(width: double.infinity)` the button spans the
    // width, as a loose Stack would shrink it to its label.
    return Stack(
      clipBehavior: Clip.none,
      fit: StackFit.passthrough,
      children: [
        button,
        if (showsFocusRing)
          Positioned(
            left: -4,
            top: -4,
            right: -4,
            bottom: -4,
            child: IgnorePointer(
              child: DecoratedBox(
                decoration: BoxDecoration(
                  border: Border.all(color: colors.primary, width: 2),
                  borderRadius: BorderRadius.circular(RuviaRadius.md + 4),
                ),
              ),
            ),
          ),
      ],
    );
  }

  (Color, Color, Color?) _colors(RuviaColors colors) {
    return switch (widget.type) {
      RuviaButtonType.primary => (colors.primary, colors.onPrimary, null),
      RuviaButtonType.secondary => (colors.surface, colors.ink, colors.lineStrong),
      RuviaButtonType.ghost => (Colors.transparent, colors.ink, null),
      RuviaButtonType.danger => (Colors.transparent, colors.errorText, null),
      // On-primary reads on error-text in both themes: white on the dark red, navy on the light one.
      RuviaButtonType.emergency => (colors.errorText, colors.onPrimary, null),
    };
  }

  Widget _label() {
    final icon = widget.icon;
    if (icon == null) return Text(widget.label);

    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: RuviaSize.iconSmall),
        const SizedBox(width: RuviaSpacing.space2),
        Flexible(child: Text(widget.label)),
      ],
    );
  }
}
