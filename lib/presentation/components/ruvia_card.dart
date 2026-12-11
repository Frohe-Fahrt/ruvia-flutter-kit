import "package:flutter/material.dart";
import "package:ruvia_kit/config/ruvia_colors.dart";
import "package:ruvia_kit/config/ruvia_dimensions.dart";

/// A section of a page on the surface colour, as high as its children, which are
/// stacked [spacing] apart.
class RuviaCard extends StatelessWidget {
  final List<Widget> children;
  final double spacing;

  const RuviaCard({super.key, required this.children, this.spacing = RuviaSpacing.space4});

  @override
  Widget build(BuildContext context) {
    final colors = RuviaColors.of(context);

    return Container(
      padding: const EdgeInsets.all(RuviaSpacing.space4),
      decoration: BoxDecoration(color: colors.surface, borderRadius: BorderRadius.circular(RuviaRadius.lg), boxShadow: colors.shadowCard),
      child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, spacing: spacing, children: children),
    );
  }
}
