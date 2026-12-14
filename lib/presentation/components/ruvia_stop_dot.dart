import "package:flutter/material.dart";
import "package:ruvia_kit/config/ruvia_colors.dart";
import "package:ruvia_kit/config/ruvia_dimensions.dart";
import "package:ruvia_kit/logic/models/enums/stop_place_kind.dart";
import "package:ruvia_kit/presentation/components/map/ruvia_map_area.dart";
import "package:ruvia_kit/presentation/components/stop_place/ruvia_stop_place_sign.dart";
import "package:ruvia_kit/presentation/components/ruvia_vehicle_dot.dart";

/// The dot of a trip's stop, as `RuviaAreaMap` marks it: green where passengers board,
/// ink with a light centre where they alight. Of the vehicle it is a `RuviaVehicleDot`,
/// of a stop place a `RuviaStopPlaceSign`.
class RuviaStopDot extends StatelessWidget {
  final RuviaMapMarkerType type;

  const RuviaStopDot({super.key, required this.type});

  @override
  Widget build(BuildContext context) {
    final colors = RuviaColors.of(context);

    return switch (type) {
      RuviaMapMarkerType.pickUp => _Dot(color: colors.green),
      RuviaMapMarkerType.dropOff => _Dot(color: colors.ink, centre: colors.surface),
      RuviaMapMarkerType.vehicle => const RuviaVehicleDot(),
      RuviaMapMarkerType.stopPlace => const RuviaStopPlaceSign(kind: StopPlaceKind.stop),
      RuviaMapMarkerType.virtualStopPlace => const RuviaStopPlaceSign(kind: StopPlaceKind.virtualStop),
    };
  }
}

class _Dot extends StatelessWidget {
  final Color color;
  final Color? centre;

  const _Dot({required this.color, this.centre});

  @override
  Widget build(BuildContext context) {
    final centre = this.centre;

    return Container(
      width: RuviaSize.stop,
      height: RuviaSize.stop,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: color,
        shape: BoxShape.circle,
        boxShadow: [BoxShadow(color: RuviaColors.of(context).surface, spreadRadius: 3)],
      ),
      child: centre == null
          ? null
          : Container(
              width: 6,
              height: 6,
              decoration: BoxDecoration(color: centre, shape: BoxShape.circle),
            ),
    );
  }
}
