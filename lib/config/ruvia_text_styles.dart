import "package:flutter/material.dart";
import "package:ruvia_kit/config/ruvia_fonts.dart";

/// The RUVIA text styles the `TextTheme` has no role for, as a theme extension.
class RuviaTextStyles extends ThemeExtension<RuviaTextStyles> {
  /// Times, prices and key figures: 24/32 SemiBold with tabular figures, so digits
  /// never shift.
  final TextStyle number;

  const RuviaTextStyles({required this.number});

  /// The styles in [ink], the text colour of one mode.
  static RuviaTextStyles withColor(Color ink) {
    return RuviaTextStyles(
      number: TextStyle(fontFamily: RuviaFonts.semiBold, fontSize: 24, height: 32 / 24, color: ink, fontFeatures: const [FontFeature.tabularFigures()]),
    );
  }

  /// The styles of the theme around [context].
  static RuviaTextStyles of(BuildContext context) => Theme.of(context).extension<RuviaTextStyles>()!;

  @override
  RuviaTextStyles copyWith({TextStyle? number}) {
    return RuviaTextStyles(number: number ?? this.number);
  }

  @override
  RuviaTextStyles lerp(RuviaTextStyles? other, double t) {
    if (other == null) return this;
    return RuviaTextStyles(number: TextStyle.lerp(number, other.number, t)!);
  }
}
