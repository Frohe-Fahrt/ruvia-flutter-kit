import "package:flutter/material.dart";
import "package:ruvia_kit/config/ruvia_colors.dart";
import "package:ruvia_kit/config/ruvia_dimensions.dart";
import "package:ruvia_kit/config/ruvia_fonts.dart";
import "package:ruvia_kit/l10n/ruvia_kit_localizations.dart";
import "package:ruvia_kit/logic/models/nearby_stop_place.dart";
import "package:ruvia_kit/presentation/components/stop_place/ruvia_stop_place_sign.dart";
import "package:ruvia_kit/presentation/components/stop_place/ruvia_walk.dart";
import "package:ruvia_kit/presentation/components/ruvia_focus_ring.dart";

/// A choice of one of the stop places near a place, as `nearbyStopPlaces` answers them:
/// below its [title], one row each in the order given, with a radio, the stop place's
/// sign, its name, and its kind with the walk to it, such as "Haltestelle · 280 m,
/// 4 Min. zu Fuß". A tap on a row chooses its stop place. With no stop places it shows
/// nothing, so the screen says why.
class RuviaStopPlaceChoice extends StatelessWidget {
  /// What the stop places are for, such as "Einstieg an der Haltestelle".
  final String title;
  final List<NearbyStopPlace> stopPlaces;

  /// The id of the stop place chosen; with none, no row is marked.
  final String? selectedId;
  final Function(NearbyStopPlace) onChanged;
  final bool enabled;

  const RuviaStopPlaceChoice({super.key, required this.title, required this.stopPlaces, this.selectedId, required this.onChanged, this.enabled = true});

  @override
  Widget build(BuildContext context) {
    if (stopPlaces.isEmpty) return const SizedBox.shrink();
    final textTheme = Theme.of(context).textTheme;
    final colors = RuviaColors.of(context);

    return Semantics(
      label: title,
      container: true,
      explicitChildNodes: true,
      child: RadioGroup<String>(
        groupValue: selectedId,
        onChanged: (id) => _choose(id),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            ExcludeSemantics(
              child: Text(title, style: textTheme.bodySmall?.copyWith(fontFamily: RuviaFonts.medium)),
            ),
            // Room for the focus ring of the first row, which reaches above it.
            const SizedBox(height: RuviaFocusRing.outset),
            for (final (index, nearby) in stopPlaces.indexed) ...[
              if (index > 0) Divider(height: 1, thickness: 1, color: colors.line),
              _Row(key: Key("stopPlaceChoice-${nearby.stopPlace.id}"), nearby: nearby, enabled: enabled, onTap: () => onChanged(nearby)),
            ],
          ],
        ),
      ),
    );
  }

  void _choose(String? id) {
    final nearby = stopPlaces.where((nearby) => nearby.stopPlace.id == id).firstOrNull;
    if (nearby != null) onChanged(nearby);
  }
}

class _Row extends StatelessWidget {
  final NearbyStopPlace nearby;
  final bool enabled;
  final Function() onTap;

  const _Row({super.key, required this.nearby, required this.enabled, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final colors = RuviaColors.of(context);
    final l10n = RuviaKitLocalizations.of(context)!;
    final stopPlace = nearby.stopPlace;
    final walk = RuviaWalk.text(context, metres: nearby.walkMetres, seconds: nearby.walkSeconds);

    // One choice for a screen reader: the radio, named by the stop place and its walk.
    // The radio takes the keyboard's focus, as the group's arrow keys move it, and the
    // row shows it.
    return MergeSemantics(
      child: RuviaFocusRing(
        borderRadius: BorderRadius.circular(RuviaRadius.md),
        child: InkWell(
          onTap: enabled ? onTap : null,
          canRequestFocus: false,
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: RuviaSize.control + RuviaSpacing.space2),
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: RuviaSpacing.space1 + 2),
              child: Row(
                spacing: RuviaSpacing.space3,
                children: [
                  Radio<String>(
                    value: stopPlace.id,
                    enabled: enabled,
                    activeColor: colors.ink,
                    materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                    visualDensity: VisualDensity.compact,
                  ),
                  RuviaStopPlaceSign(kind: stopPlace.kind),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(stopPlace.name, style: textTheme.bodyMedium?.copyWith(fontFamily: RuviaFonts.semiBold)),
                        Text(l10n.stopPlaceDetail(stopPlace.kind.getName(context), walk), style: textTheme.bodySmall?.copyWith(color: colors.inkMuted)),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
