import "package:flutter/material.dart";

/// The one loading indicator: it owns the sizes, so a spinner of one kind is the
/// same size on every screen.
class Spinner extends StatelessWidget {
  final double size;
  final Color? color;
  final bool _onPrimary;

  /// A page or section is loading; the caller centres it.
  const Spinner.page({super.key}) : size = 24, color = null, _onPrimary = false;

  /// In place of a button's label; in the colour of a filled button's text unless
  /// [color] is passed.
  const Spinner.button({super.key, this.color}) : size = 29, _onPrimary = true;

  /// Beside or inside other content.
  const Spinner.inline({super.key, this.color}) : size = 20, _onPrimary = false;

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
