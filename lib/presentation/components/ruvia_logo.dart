import "package:flutter/material.dart";
import "package:ruvia_kit/config/ruvia_colors.dart";
import "package:ruvia_kit/config/ruvia_fonts.dart";

/// The RUVIA word mark, set in Poppins Bold: "RU" in ink, "VIA" in green, never in
/// one colour. 24 in a header bar, 20 in an app header, 48 on a start page.
class RuviaLogo extends StatelessWidget {
  final double fontSize;

  const RuviaLogo({super.key, this.fontSize = 24});

  // The brand name is the mark itself, not copy, so it is the same in every language.
  static const String _brandName = "RUVIA";

  @override
  Widget build(BuildContext context) {
    final colors = RuviaColors.of(context);

    return Semantics(
      label: _brandName,
      image: true,
      excludeSemantics: true,
      child: Text.rich(
        TextSpan(
          style: TextStyle(fontFamily: RuviaFonts.bold, fontSize: fontSize, height: 1, letterSpacing: -0.02 * fontSize, color: colors.ink),
          children: [
            TextSpan(text: _brandName.substring(0, 2)),
            TextSpan(
              text: _brandName.substring(2),
              style: TextStyle(color: colors.green),
            ),
          ],
        ),
      ),
    );
  }
}
