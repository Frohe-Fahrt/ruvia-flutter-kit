import "package:flutter/material.dart";

/// The one loading indicator: it owns the sizes, so a spinner of one kind is the
/// same size on every screen.
///
/// A spinner fills its whole square, where an icon's glyph keeps a margin inside its
/// box, so each kind is drawn smaller than what it stands beside and leaves room
/// around it: about two fifths of a button's height, and the height of a line of body
/// text.
class Spinner extends StatelessWidget {
  final double size;
  final Color? color;
  final bool _onPrimary;

  /// A page or section is loading; the caller centres it.
  const Spinner.page({super.key}) : size = 24, color = null, _onPrimary = false;

  /// In place of a button's label; in the colour of a filled button's text unless
  /// [color] is passed. 11 px clear of a 40 px button's edges.
  const Spinner.button({super.key, this.color}) : size = 18, _onPrimary = true;

  /// Beside a line of text, inside a field or in place of a small icon.
  const Spinner.inline({super.key, this.color}) : size = 16, _onPrimary = false;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    return SizedBox(
      width: size,
      height: size,
      child: CircularProgressIndicator(
        valueColor: AlwaysStoppedAnimation<Color>(color ?? (_onPrimary ? colorScheme.onPrimary : colorScheme.primary)),
        strokeWidth: 2.0,
      ),
    );
  }
}
