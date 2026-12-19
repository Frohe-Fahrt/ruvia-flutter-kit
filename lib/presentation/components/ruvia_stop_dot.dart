import "package:flutter/material.dart";
import "package:ruvia_kit/config/ruvia_colors.dart";
import "package:ruvia_kit/config/ruvia_dimensions.dart";
import "package:ruvia_kit/logic/models/enums/stop_place_kind.dart";
import "package:ruvia_kit/presentation/components/map/ruvia_map_area.dart";
import "package:ruvia_kit/presentation/components/stop_place/ruvia_stop_place_sign.dart";
import "package:ruvia_kit/presentation/components/ruvia_vehicle_dot.dart";

/// The dot of a trip's stop, as `RuviaAreaMap` marks it: green where passengers board,
/// ink with a light centre where they alight. Of the vehicle it is a `RuviaVehicleDot`,
/// of a stop place a `RuviaStopPlaceSign`. Of a vehicle among many it is the map's calm,
/// warning or alert dot, so a legend shows what the map draws.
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
      RuviaMapMarkerType.vehicleCalm => _Dot(color: colors.inkMuted, size: _calmSize, ring: 2),
      RuviaMapMarkerType.vehicleWarning => _FlaggedVehicleDot(color: colors.gold),
      RuviaMapMarkerType.vehicleAlert => _FlaggedVehicleDot(color: colors.error),
      RuviaMapMarkerType.stopPlace => const RuviaStopPlaceSign(kind: StopPlaceKind.stop),
      RuviaMapMarkerType.virtualStopPlace => const RuviaStopPlaceSign(kind: StopPlaceKind.virtualStop),
    };
  }
}

/// A calm vehicle's dot is as small as `RuviaAreaMap` draws it: a radius of 5.
const double _calmSize = 10;

class _Dot extends StatelessWidget {
  final Color color;
  final Color? centre;
  final double size;
  final double ring;

  const _Dot({required this.color, this.centre, this.size = RuviaSize.stop, this.ring = 3});

  @override
  Widget build(BuildContext context) {
    final centre = this.centre;

    return Container(
      width: size,
      height: size,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: color,
        shape: BoxShape.circle,
        boxShadow: [BoxShadow(color: RuviaColors.of(context).surface, spreadRadius: ring)],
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

/// A vehicle that deviates or is in trouble, as `RuviaAreaMap` draws it: a vehicle's dot
/// in [color] on a halo of it, its radius 14 and its opacity 0.28.
class _FlaggedVehicleDot extends StatelessWidget {
  final Color color;

  const _FlaggedVehicleDot({required this.color});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 28,
      height: 28,
      alignment: Alignment.center,
      decoration: BoxDecoration(color: color.withValues(alpha: 0.28), shape: BoxShape.circle),
      child: Container(
        width: RuviaSize.vehicle,
        height: RuviaSize.vehicle,
        decoration: BoxDecoration(
          color: color,
          shape: BoxShape.circle,
          boxShadow: [BoxShadow(color: RuviaColors.of(context).surface, spreadRadius: 3)],
        ),
      ),
    );
  }
}
