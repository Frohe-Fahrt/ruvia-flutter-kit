import "package:flutter/material.dart";
import "package:ruvia_kit/config/ruvia_colors.dart";
import "package:ruvia_kit/config/ruvia_dimensions.dart";
import "package:ruvia_kit/logic/models/enums/stop_place_kind.dart";
import "package:ruvia_kit/presentation/components/map/ruvia_map_area.dart";
import "package:ruvia_kit/presentation/components/map/ruvia_vehicle_badge.dart";
import "package:ruvia_kit/presentation/components/stop_place/ruvia_stop_place_sign.dart";
import "package:ruvia_kit/presentation/components/ruvia_vehicle_dot.dart";

/// The dot of a trip's stop, as `RuviaAreaMap` marks it: green where passengers board,
/// ink with a light centre where they alight. Of the vehicle it is a `RuviaVehicleDot`,
/// of a stop place a `RuviaStopPlaceSign`. Of a vehicle among many it is the map's calm,
/// warning or alert badge, a flagged one on its halo, so a legend shows what the map
/// draws, smaller.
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
      RuviaMapMarkerType.vehicleCalm => const RuviaVehicleBadge(type: RuviaMapMarkerType.vehicleCalm, size: _calmSize),
      RuviaMapMarkerType.vehicleWarning => _FlaggedVehicleDot(type: type, color: colors.gold),
      RuviaMapMarkerType.vehicleAlert => _FlaggedVehicleDot(type: type, color: colors.error),
      RuviaMapMarkerType.stopPlace => const RuviaStopPlaceSign(kind: StopPlaceKind.stop),
      RuviaMapMarkerType.virtualStopPlace => const RuviaStopPlaceSign(kind: StopPlaceKind.virtualStop),
    };
  }
}

/// In a legend, a calm vehicle's badge is a little smaller than a flagged one's, as on
/// the map; a flagged one's halo reaches as far beyond it, in share, as on the map.
const double _calmSize = 16;
const double _flaggedHaloSize = 28;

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

/// A vehicle that deviates or is in trouble, as `RuviaAreaMap` draws it: its badge on
/// a halo of [color] at the map's opacity of 0.28.
class _FlaggedVehicleDot extends StatelessWidget {
  final RuviaMapMarkerType type;
  final Color color;

  const _FlaggedVehicleDot({required this.type, required this.color});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: _flaggedHaloSize,
      height: _flaggedHaloSize,
      alignment: Alignment.center,
      decoration: BoxDecoration(color: color.withValues(alpha: 0.28), shape: BoxShape.circle),
      child: RuviaVehicleBadge(type: type, size: RuviaSize.vehicle),
    );
  }
}
