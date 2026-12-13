import "package:flutter/material.dart";
import "package:flutter/semantics.dart";
import "package:ruvia_kit/config/ruvia_colors.dart";
import "package:ruvia_kit/config/ruvia_dimensions.dart";
import "package:ruvia_kit/l10n/ruvia_kit_localizations.dart";

/// The field of `RuviaTimeField` and `RuviaDateField` when nothing is typed into it: it
/// looks like a `RuviaField`, with its label above and its error or help below. A click,
/// a tap, Enter or Space calls [onPressed], which opens the wheels or the calendar.
///
/// [dense] makes it as high as the portal's small controls and leaves out the label,
/// which only a screen reader then reads, and the line below: an error only turns the
/// border red, and the row the field stands in says what is wrong.
///
/// A box too narrow for its [icon] beside the whole text shows the text alone. It
/// decides by its width, so it cannot stand in a layout that asks for its intrinsic
/// width, such as `IntrinsicWidth`.
class RuviaPickerBox extends StatefulWidget {
  /// The padding of a [dense] box.
  static const EdgeInsets densePadding = EdgeInsets.symmetric(horizontal: RuviaSpacing.space3, vertical: RuviaSpacing.space2);

  /// The room a Material 3 decorator keeps between an icon or the outline and the text.
  static const double _gap = 4;

  final String label;

  /// What the field holds; empty shows [hintText].
  final String text;
  final String hintText;

  /// What a screen reader says the empty field is for; [hintText] without one.
  final String? semanticsHint;
  final IconData icon;
  final String? errorText;
  final String? helperText;
  final bool dense;
  final bool enabled;
  final VoidCallback onPressed;

  /// Empties the field; without it, or while the field is empty, there is no button for it.
  final VoidCallback? onCleared;

  const RuviaPickerBox({
    super.key,
    required this.label,
    required this.text,
    required this.hintText,
    this.semanticsHint,
    required this.icon,
    this.errorText,
    this.helperText,
    this.dense = false,
    this.enabled = true,
    required this.onPressed,
    this.onCleared,
  });

  /// The width of the icon at the start of a box, [dense] or not.
  static double iconWidth({required bool dense}) => dense ? 36 : 44;

  /// Whether [text] fits beside the icon in a box [width] wide, after the outline's
  /// padding, or a clear button at the end where [clearShown]. [textExtra] is room the
  /// text needs beside it, such as a text field's for its cursor.
  static bool iconFits(
    BuildContext context, {
    required double width,
    required String text,
    TextStyle? style,
    required bool dense,
    required bool clearShown,
    double textExtra = 0,
  }) {
    if (!width.isFinite) return true;
    final textDirection = Directionality.of(context);
    final padding = (dense ? densePadding : Theme.of(context).inputDecorationTheme.contentPadding ?? EdgeInsets.zero).resolve(textDirection);
    final painter = TextPainter(
      text: TextSpan(text: text, style: style),
      textDirection: textDirection,
      textScaler: MediaQuery.textScalerOf(context),
      maxLines: 1,
    )..layout();
    final textWidth = painter.width;
    painter.dispose();
    final end = clearShown ? _gap + kMinInteractiveDimension : padding.right + _gap;
    return _gap + iconWidth(dense: dense) + textWidth + textExtra + end <= width;
  }

  @override
  State<RuviaPickerBox> createState() => _RuviaPickerBoxState();
}

class _RuviaPickerBoxState extends State<RuviaPickerBox> {
  bool _focused = false;
  bool _hovered = false;

  @override
  Widget build(BuildContext context) {
    final l10n = RuviaKitLocalizations.of(context)!;
    final colors = RuviaColors.of(context);
    final textTheme = Theme.of(context).textTheme;
    final error = widget.errorText;
    final subtext = widget.dense ? null : (error ?? widget.helperText);
    final onCleared = widget.onCleared;
    final empty = widget.text.isEmpty;
    final clearShown = onCleared != null && !empty && widget.enabled;
    final shown = empty ? widget.hintText : widget.text;
    final style = textTheme.bodyLarge?.copyWith(
      color: empty || !widget.enabled ? colors.inkMuted : colors.ink,
      fontFeatures: const [FontFeature.tabularFigures()],
    );

    final box = Semantics(
      container: true,
      button: true,
      enabled: widget.enabled,
      label: widget.label,
      value: empty ? null : widget.text,
      hint: empty ? (widget.semanticsHint ?? widget.hintText) : null,
      validationResult: error == null ? SemanticsValidationResult.none : SemanticsValidationResult.invalid,
      child: InkWell(
        onTap: widget.enabled ? widget.onPressed : null,
        onFocusChange: (focused) => setState(() => _focused = focused),
        onHover: (hovered) => setState(() => _hovered = hovered),
        mouseCursor: widget.enabled ? SystemMouseCursors.click : SystemMouseCursors.basic,
        borderRadius: BorderRadius.circular(RuviaRadius.md),
        child: LayoutBuilder(
          builder: (context, constraints) => InputDecorator(
            isFocused: _focused,
            isHovering: _hovered,
            decoration: InputDecoration(
              enabled: widget.enabled,
              // An empty error widget turns the border red and takes no room.
              error: error == null ? null : const SizedBox.shrink(),
              constraints: BoxConstraints(minHeight: widget.dense ? RuviaSize.controlSmall : RuviaSize.control),
              contentPadding: widget.dense ? RuviaPickerBox.densePadding : null,
              prefixIcon: RuviaPickerBox.iconFits(context, width: constraints.maxWidth, text: shown, style: style, dense: widget.dense, clearShown: clearShown)
                  ? Icon(widget.icon, size: RuviaSize.iconSmall)
                  : null,
              prefixIconConstraints: BoxConstraints(
                minWidth: RuviaPickerBox.iconWidth(dense: widget.dense),
                minHeight: RuviaSize.controlSmall,
              ),
              suffixIcon: clearShown
                  ? IconButton(
                      key: const Key("ruviaPickerClear"),
                      icon: Icon(Icons.close, size: RuviaSize.iconSmall, color: colors.inkMuted),
                      tooltip: l10n.pickerClear(widget.label),
                      visualDensity: VisualDensity.compact,
                      onPressed: onCleared,
                    )
                  : null,
            ),
            // Read out as the button's value; the box only shows it, or the hint in its place.
            child: ExcludeSemantics(
              child: Text(shown, maxLines: 1, overflow: TextOverflow.ellipsis, style: style),
            ),
          ),
        ),
      ),
    );

    if (widget.dense) return box;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        ExcludeSemantics(
          child: Text(widget.label, style: textTheme.bodySmall?.copyWith(color: colors.inkMuted)),
        ),
        const SizedBox(height: RuviaSpacing.space1),
        box,
        if (subtext != null) ...[
          const SizedBox(height: RuviaSpacing.space1),
          // A live region, so a screen reader reads out a new error or notice.
          Semantics(
            liveRegion: true,
            child: Text(subtext, style: textTheme.bodySmall?.copyWith(color: error == null ? colors.inkMuted : colors.errorText)),
          ),
        ],
      ],
    );
  }
}
