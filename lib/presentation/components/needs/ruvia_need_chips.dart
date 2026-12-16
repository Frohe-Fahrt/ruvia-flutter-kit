import "package:flutter/material.dart";
import "package:ruvia_kit/config/ruvia_colors.dart";
import "package:ruvia_kit/config/ruvia_dimensions.dart";
import "package:ruvia_kit/config/ruvia_fonts.dart";
import "package:ruvia_kit/logic/models/enums/passenger_need.dart";

/// The needs of a ride as pills with their icons, to read: a wheelchair first when the
/// ride carries [wheelchairs], then its [needs]. Nothing when there are none.
class RuviaNeedChips extends StatelessWidget {
  final List<PassengerNeed> needs;
  final int wheelchairs;

  const RuviaNeedChips({super.key, required this.needs, this.wheelchairs = 0});

  @override
  Widget build(BuildContext context) {
    final shown = PassengerNeed.ofRide(needs, wheelchairs: wheelchairs);

    if (shown.isEmpty) return const SizedBox.shrink();

    return Wrap(
      spacing: RuviaSpacing.space2,
      runSpacing: RuviaSpacing.space2,
      children: [for (final need in shown) _NeedChip(key: Key("needChip-${need.label}"), need: need)],
    );
  }
}

class _NeedChip extends StatelessWidget {
  final PassengerNeed need;

  const _NeedChip({super.key, required this.need});

  @override
  Widget build(BuildContext context) {
    final colors = RuviaColors.of(context);

    return Container(
      padding: const EdgeInsetsDirectional.fromSTEB(RuviaSpacing.space2, RuviaSpacing.space1, RuviaSpacing.space3, RuviaSpacing.space1),
      decoration: BoxDecoration(color: colors.track, borderRadius: BorderRadius.circular(RuviaRadius.full)),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        spacing: RuviaSpacing.space1,
        children: [
          ExcludeSemantics(
            child: Icon(need.icon, size: RuviaSize.iconSmall, color: colors.ink),
          ),
          Flexible(
            child: Text(
              need.getName(context),
              style: Theme.of(context).textTheme.labelLarge?.copyWith(fontFamily: RuviaFonts.medium, color: colors.ink),
            ),
          ),
        ],
      ),
    );
  }
}
