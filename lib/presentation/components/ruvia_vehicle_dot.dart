import "package:flutter/material.dart";
import "package:ruvia_kit/config/ruvia_colors.dart";
import "package:ruvia_kit/config/ruvia_dimensions.dart";

/// The dot of a ride's vehicle, as `RuviaAreaMap` marks it: gold with an ink centre.
class RuviaVehicleDot extends StatelessWidget {
  const RuviaVehicleDot({super.key});

  @override
  Widget build(BuildContext context) {
    final colors = RuviaColors.of(context);

    return Container(
      width: RuviaSize.vehicle,
      height: RuviaSize.vehicle,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: colors.gold,
        shape: BoxShape.circle,
        boxShadow: [BoxShadow(color: colors.surface, spreadRadius: 3)],
      ),
      child: Container(
        width: 6,
        height: 6,
        decoration: BoxDecoration(color: colors.ink, shape: BoxShape.circle),
      ),
    );
  }
}
