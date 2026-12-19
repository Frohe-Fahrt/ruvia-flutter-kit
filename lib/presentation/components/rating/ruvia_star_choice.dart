import "package:flutter/material.dart";
import "package:ruvia_kit/config/ruvia_colors.dart";
import "package:ruvia_kit/l10n/ruvia_kit_localizations.dart";
import "package:ruvia_kit/presentation/components/rating/ruvia_star.dart";
import "package:ruvia_kit/presentation/components/ruvia_focus_ring.dart";

/// Five stars to rate with, each a tap target of 52: a tap gives that many stars, the
/// stars up to it fill, and the stars given stand below in words, "2 of 5 stars", once
/// some are. A screen reader hears the five as a group of choices, each "n of 5 stars"
/// and whether it is the one chosen.
class RuviaStarChoice extends StatelessWidget {
  /// The stars given, 1 to 5, or null while none are.
  final int? value;

  /// Gets the stars given with a tap.
  final Function(int) onChanged;
  final bool enabled;

  const RuviaStarChoice({super.key, required this.value, required this.onChanged, this.enabled = true});

  @override
  Widget build(BuildContext context) {
    final l10n = RuviaKitLocalizations.of(context)!;
    final value = this.value;

    return Column(
      mainAxisSize: MainAxisSize.min,
      spacing: 4,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          spacing: 2,
          children: [
            for (var stars = 1; stars <= 5; stars++)
              _StarButton(
                key: Key("star-$stars"),
                label: l10n.starsOfFive(stars),
                filled: value != null && stars <= value,
                chosen: stars == value,
                onTap: enabled ? () => onChanged(stars) : null,
              ),
          ],
        ),
        if (value != null)
          ExcludeSemantics(
            child: Text(
              l10n.starsOfFive(value),
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.bodySmall?.copyWith(color: RuviaColors.of(context).ink),
            ),
          ),
      ],
    );
  }
}

class _StarButton extends StatelessWidget {
  final String label;
  final bool filled;
  final bool chosen;
  final Function()? onTap;

  const _StarButton({super.key, required this.label, required this.filled, required this.chosen, required this.onTap});

  static const double _target = 52;
  static const double _star = 40;

  @override
  Widget build(BuildContext context) {
    // One node that takes the tap and the keyboard's focus from the InkResponse, with the
    // label and state from here.
    return MergeSemantics(
      child: Semantics(
        label: label,
        checked: chosen,
        inMutuallyExclusiveGroup: true,
        enabled: onTap != null,
        child: RuviaFocusRing(
          borderRadius: BorderRadius.circular(_target / 2),
          child: InkResponse(
            onTap: onTap,
            radius: _target / 2,
            child: SizedBox.square(
              dimension: _target,
              child: Center(
                child: RuviaStar(kind: filled ? RuviaStarKind.filled : RuviaStarKind.empty, size: _star),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
