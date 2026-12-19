import "package:flutter/material.dart";
import "package:flutter/semantics.dart";
import "package:flutter/services.dart";
import "package:ruvia_kit/config/ruvia_colors.dart";
import "package:ruvia_kit/config/ruvia_dimensions.dart";
import "package:ruvia_kit/presentation/components/ruvia_field_spinner.dart";

/// A text field with its label always visible above it, never only a placeholder.
///
/// Field surface with a 1 px line-strong border; on focus the border turns primary
/// and twice as strong; an error turns it red and shows below it, flush left, in
/// error-text: the [validator]'s error first, else [errorText]. The box's look
/// comes from the theme's `InputDecorationTheme`.
class RuviaField extends StatelessWidget {
  final String label;
  final TextEditingController controller;
  final String? errorText;
  final String? helperText;
  final String? hintText;
  final IconData? icon;
  final TextInputType? keyboardType;
  final TextInputAction? textInputAction;
  final Iterable<String>? autofillHints;
  final List<TextInputFormatter>? inputFormatters;
  final FormFieldValidator<String>? validator;
  final Function(String)? onChanged;
  final Function(String)? onSubmitted;
  final TextStyle? style;
  final bool autofocus;
  final bool enabled;
  final bool autocorrect;

  /// Hides what is typed, as for a password.
  final bool obscureText;

  /// A widget at the end of the box, such as a button that shows a hidden password.
  final Widget? suffixIcon;

  /// What the field asked for is loading, such as what a search finds: a
  /// [RuviaFieldSpinner] takes the end of the box, in place of [suffixIcon].
  final bool loading;

  /// The room kept around the field when it scrolls into view above the keyboard.
  final EdgeInsets scrollPadding;

  /// The lines the box is high at first, for a text of several paragraphs. Enter then
  /// starts a new line.
  final int minLines;

  /// The lines the box grows to before it scrolls; at least [minLines].
  final int maxLines;

  // A hint wraps where text at 200 % no longer fits it on the box's one line, which a
  // text field would cut short (WCAG 1.4.4).
  static const int _hintMaxLines = 4;

  const RuviaField({
    super.key,
    required this.label,
    required this.controller,
    this.errorText,
    this.helperText,
    this.hintText,
    this.icon,
    this.keyboardType,
    this.textInputAction,
    this.autofillHints,
    this.inputFormatters,
    this.validator,
    this.onChanged,
    this.onSubmitted,
    this.style,
    this.autofocus = false,
    this.enabled = true,
    this.autocorrect = true,
    this.obscureText = false,
    this.suffixIcon,
    this.loading = false,
    this.scrollPadding = defaultScrollPadding,
    this.minLines = 1,
    this.maxLines = 1,
  }) : assert(minLines >= 1 && maxLines >= minLines);

  /// Keeps an error below the field and the button under it in view.
  static const EdgeInsets defaultScrollPadding = EdgeInsets.fromLTRB(20, 20, 20, 120);

  @override
  Widget build(BuildContext context) {
    final colors = RuviaColors.of(context);
    final textTheme = Theme.of(context).textTheme;
    final icon = this.icon;
    final validator = this.validator;

    // A FormField of its own, around a plain TextField, so the error and the helper
    // sit flush left under the box, as the label sits above it; the theme's
    // decorator would indent them. The validator reads the controller, which the
    // screen may clear.
    return FormField<String>(
      validator: validator == null ? null : (_) => validator(controller.text),
      autovalidateMode: AutovalidateMode.onUserInteractionIfError,
      enabled: enabled,
      builder: (field) {
        final error = field.errorText ?? errorText;
        final subtext = error ?? helperText;

        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          mainAxisSize: MainAxisSize.min,
          children: [
            ExcludeSemantics(
              child: Text(label, style: textTheme.bodySmall?.copyWith(color: colors.inkMuted)),
            ),
            const SizedBox(height: RuviaSpacing.space1),
            Semantics(
              label: label,
              // The form marks only its validator's errors; an error passed in counts too.
              validationResult: error == null ? SemanticsValidationResult.none : SemanticsValidationResult.invalid,
              child: TextField(
                controller: controller,
                style: style ?? textTheme.bodyLarge,
                keyboardType: keyboardType,
                minLines: minLines,
                maxLines: maxLines,
                textInputAction: textInputAction,
                autofillHints: autofillHints,
                inputFormatters: inputFormatters,
                onChanged: (value) {
                  field.didChange(value);
                  onChanged?.call(value);
                },
                onSubmitted: onSubmitted,
                autofocus: autofocus,
                enabled: enabled,
                autocorrect: autocorrect,
                obscureText: obscureText,
                enableSuggestions: !obscureText,
                scrollPadding: scrollPadding,
                decoration: InputDecoration(
                  hintText: hintText,
                  hintMaxLines: _hintMaxLines,
                  // An empty error widget turns the border red and takes no room.
                  error: error == null ? null : const SizedBox.shrink(),
                  constraints: const BoxConstraints(minHeight: RuviaSize.control),
                  prefixIcon: icon == null ? null : Icon(icon, size: RuviaSize.iconSmall),
                  suffixIcon: loading ? const RuviaFieldSpinner() : suffixIcon,
                ),
              ),
            ),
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
      },
    );
  }
}
