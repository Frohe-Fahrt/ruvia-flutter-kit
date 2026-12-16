import "package:flutter/material.dart";
import "package:ruvia_kit/l10n/ruvia_kit_localizations.dart";
import "package:ruvia_kit/presentation/components/rating/ruvia_star.dart";

/// A rating of [stars] out of five to read: five stars side by side, the first [stars]
/// filled. A screen reader hears „2 von 5 Sternen“.
class RuviaStars extends StatelessWidget {
  final int stars;
  final double size;

  const RuviaStars({super.key, required this.stars, this.size = 18}) : assert(stars >= 0 && stars <= 5);

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: RuviaKitLocalizations.of(context)!.starsOfFive(stars),
      image: true,
      excludeSemantics: true,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        spacing: 2,
        children: [for (var star = 1; star <= 5; star++) RuviaStar(kind: star <= stars ? RuviaStarKind.filled : RuviaStarKind.empty, size: size)],
      ),
    );
  }
}
