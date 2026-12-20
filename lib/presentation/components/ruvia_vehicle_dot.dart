import "package:flutter/material.dart";
import "package:ruvia_kit/config/ruvia_dimensions.dart";
import "package:ruvia_kit/presentation/components/map/ruvia_map_area.dart";
import "package:ruvia_kit/presentation/components/map/ruvia_vehicle_badge.dart";

/// The badge of a ride's vehicle, as `RuviaAreaMap` marks it: gold with a bus in navy.
class RuviaVehicleDot extends StatelessWidget {
  const RuviaVehicleDot({super.key});

  @override
  Widget build(BuildContext context) => const RuviaVehicleBadge(type: RuviaMapMarkerType.vehicle, size: RuviaSize.vehicle);
}
