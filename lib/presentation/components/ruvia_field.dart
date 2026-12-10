import "package:flutter/material.dart";
import "package:flutter/services.dart";
import "package:ruvia_kit/config/ruvia_colors.dart";
import "package:ruvia_kit/config/ruvia_dimensions.dart";

/// A text field with its label always visible above it, never only a placeholder.
///
/// Field surface with a 1 px line-strong border; on focus the border turns primary
/// and twice as strong; an error turns it red and shows [errorText] below it, in
/// error-text. The look comes from the theme's `InputDecorationTheme`.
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
  });

  @override
  Widget build(BuildContext context) {
    final colors = RuviaColors.of(context);
    final textTheme = Theme.of(context).textTheme;
    final icon = this.icon;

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
          child: TextFormField(
            controller: controller,
            style: style ?? textTheme.bodyLarge,
            keyboardType: keyboardType,
            textInputAction: textInputAction,
            autofillHints: autofillHints,
            inputFormatters: inputFormatters,
            validator: validator,
            onChanged: onChanged,
            onFieldSubmitted: onSubmitted,
            autofocus: autofocus,
            enabled: enabled,
            autocorrect: autocorrect,
            decoration: InputDecoration(
              hintText: hintText,
              helperText: helperText,
              errorText: errorText,
              constraints: const BoxConstraints(minHeight: RuviaSize.control),
              prefixIcon: icon == null ? null : Icon(icon, size: RuviaSize.iconSmall),
            ),
          ),
        ),
      ],
    );
  }
}
