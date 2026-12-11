import "package:flutter/material.dart";
import "package:ruvia_kit/config/ruvia_colors.dart";
import "package:ruvia_kit/config/ruvia_dimensions.dart";
import "package:ruvia_kit/presentation/components/map/ruvia_map_area.dart";

/// The dot of a trip's stop, as `RuviaAreaMap` marks it: green where passengers board,
/// ink with a light centre where they alight.
class RuviaStopDot extends StatelessWidget {
  final RuviaMapMarkerType type;

  const RuviaStopDot({super.key, required this.type});

  @override
  Widget build(BuildContext context) {
    final colors = RuviaColors.of(context);
    final pickUp = type == RuviaMapMarkerType.pickUp;

    return Container(
      width: RuviaSize.stop,
      height: RuviaSize.stop,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: pickUp ? colors.green : colors.ink,
        shape: BoxShape.circle,
        boxShadow: [BoxShadow(color: colors.surface, spreadRadius: 3)],
      ),
      child: pickUp
          ? null
          : Container(
              width: 6,
              height: 6,
              decoration: BoxDecoration(color: colors.surface, shape: BoxShape.circle),
            ),
    );
  }
}
