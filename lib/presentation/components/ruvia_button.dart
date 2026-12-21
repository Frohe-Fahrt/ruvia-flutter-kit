import "package:flutter/material.dart";
import "package:ruvia_kit/config/ruvia_colors.dart";
import "package:ruvia_kit/config/ruvia_dimensions.dart";
import "package:ruvia_kit/presentation/components/ruvia_focus_ring.dart";
import "package:ruvia_kit/presentation/components/spinner.dart";

enum RuviaButtonType { primary, secondary, ghost, danger, emergency }

/// A button labelled with a short verb. One primary button per view; in the apps it
/// spans the width at the bottom, inside a `SizedBox(width: double.infinity)`.
///
/// 48 high in the apps, 40 when [small] (the portal, used with a mouse). A keyboard
/// focus draws a 2 px ring in primary, 2 px off the button.
class RuviaButton extends StatelessWidget {
  final RuviaButtonType type;
  final String label;
  final VoidCallback? onPressed;
  final IconData? icon;

  /// Shows a spinner over the label, which stays unseen in its place, and ignores taps;
  /// the button keeps its width.
  final bool loading;
  final bool small;

  /// What a screen reader names the button, where [label] needs what it acts on, such as
  /// „„Glätte“ bearbeiten“ for „Bearbeiten“ in a row of notices. [label] when null.
  final String? semanticsLabel;

  /// The main action of a view, in primary.
  const RuviaButton.primary({super.key, required this.label, required this.onPressed, this.icon, this.loading = false, this.small = false, this.semanticsLabel})
    : type = RuviaButtonType.primary;

  /// A side path, such as calling the driver: outlined in line-strong.
  const RuviaButton.secondary({
    super.key,
    required this.label,
    required this.onPressed,
    this.icon,
    this.loading = false,
    this.small = false,
    this.semanticsLabel,
  }) : type = RuviaButtonType.secondary;

  /// A quiet way out, such as "Later" or "Cancel": text only.
  const RuviaButton.ghost({super.key, required this.label, required this.onPressed, this.icon, this.loading = false, this.small = false, this.semanticsLabel})
    : type = RuviaButtonType.ghost;

  /// A destructive action, followed by a confirmation: text in error-text.
  const RuviaButton.danger({super.key, required this.label, required this.onPressed, this.icon, this.loading = false, this.small = false, this.semanticsLabel})
    : type = RuviaButtonType.danger;

  /// A call for help, such as raising an alarm: filled in error-text, so it stands
  /// out on any page.
  const RuviaButton.emergency({
    super.key,
    required this.label,
    required this.onPressed,
    this.icon,
    this.loading = false,
    this.small = false,
    this.semanticsLabel,
  }) : type = RuviaButtonType.emergency;

  static void _ignoreWhileLoading() {}

  @override
  Widget build(BuildContext context) {
    final colors = RuviaColors.of(context);
    final (background, foreground, border) = _colors(colors);

    final button = TextButton(
      onPressed: onPressed == null ? null : (loading ? _ignoreWhileLoading : onPressed),
      style: ButtonStyle(
        minimumSize: WidgetStatePropertyAll(Size(0, small ? RuviaSize.controlSmall : RuviaSize.control)),
        padding: WidgetStatePropertyAll(EdgeInsets.symmetric(horizontal: small ? RuviaSpacing.space4 : RuviaSpacing.space5)),
        tapTargetSize: small ? MaterialTapTargetSize.shrinkWrap : MaterialTapTargetSize.padded,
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
      child: loading ? _loadingLabel(onPressed == null ? colors.inkMuted : foreground) : _label(),
    );

    return RuviaFocusRing(borderRadius: const BorderRadius.all(Radius.circular(RuviaRadius.md)), child: button);
  }

  (Color, Color, Color?) _colors(RuviaColors colors) {
    return switch (type) {
      RuviaButtonType.primary => (colors.primary, colors.onPrimary, null),
      RuviaButtonType.secondary => (colors.surface, colors.ink, colors.lineStrong),
      RuviaButtonType.ghost => (Colors.transparent, colors.ink, null),
      RuviaButtonType.danger => (Colors.transparent, colors.errorText, null),
      // On-primary reads on error-text in both themes: white on the dark red, navy on the light one.
      RuviaButtonType.emergency => (colors.errorText, colors.onPrimary, null),
    };
  }

  // The label stays laid out under the spinner, so the buttons beside this one stay
  // where they are. At opacity 0 it gives no semantics, so it is read only once.
  Widget _loadingLabel(Color foreground) {
    return Semantics(
      label: semanticsLabel ?? label,
      child: Stack(
        alignment: Alignment.center,
        children: [
          Opacity(opacity: 0, child: _label()),
          Spinner.button(color: foreground),
        ],
      ),
    );
  }

  Widget _label() {
    final shownIcon = icon;
    if (shownIcon == null) return Text(label, semanticsLabel: semanticsLabel);

    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(shownIcon, size: RuviaSize.iconSmall),
        const SizedBox(width: RuviaSpacing.space2),
        Flexible(child: Text(label, semanticsLabel: semanticsLabel)),
      ],
    );
  }
}
