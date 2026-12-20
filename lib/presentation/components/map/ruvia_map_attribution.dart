import "package:flutter/material.dart";
import "package:ruvia_kit/config/ruvia_colors.dart";
import "package:ruvia_kit/config/ruvia_dimensions.dart";
import "package:ruvia_kit/l10n/ruvia_kit_localizations.dart";
import "package:ruvia_kit/presentation/components/map/ruvia_map_click_shield.dart";
import "package:ruvia_kit/presentation/components/ruvia_focus_ring.dart";
import "package:url_launcher/url_launcher.dart";

/// Where the kit's maps come from, in their bottom right corner in a browser: an (i) that
/// opens "OpenFreeMap © OpenMapTiles Data from OpenStreetMap", each name a link, and
/// folds it away again. It starts folded; OpenStreetMap's attribution guidelines let an
/// interactive map keep its credit behind such a button. It takes the theme's colours,
/// so it turns dark with the map. Its clicks stay its own: the map below does not get
/// them too.
class RuviaMapAttribution extends StatefulWidget {
  static final Uri openFreeMap = Uri.parse("https://openfreemap.org");
  static final Uri openMapTiles = Uri.parse("https://openmaptiles.org");
  static final Uri openStreetMap = Uri.parse("https://www.openstreetmap.org/copyright");

  /// Opens a link of the credit in a new tab; tests replace it.
  @visibleForTesting
  static Future<bool> Function(Uri url) debugOpenLink = launchUrl;

  const RuviaMapAttribution({super.key});

  @override
  State<RuviaMapAttribution> createState() => _RuviaMapAttributionState();
}

class _RuviaMapAttributionState extends State<RuviaMapAttribution> {
  bool _open = false;

  @override
  Widget build(BuildContext context) {
    final colors = RuviaColors.of(context);
    final l10n = RuviaKitLocalizations.of(context)!;
    final style = Theme.of(context).textTheme.bodySmall?.copyWith(color: colors.inkMuted);

    return RuviaMapClickShield(
      intercepting: true,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.end,
        spacing: RuviaSpacing.space1,
        children: [
          if (_open)
            Flexible(
              child: Container(
                key: const Key("mapAttributionCredits"),
                padding: const EdgeInsets.symmetric(horizontal: RuviaSpacing.space2, vertical: RuviaSpacing.space1),
                decoration: BoxDecoration(
                  color: colors.surface,
                  border: Border.all(color: colors.line),
                  borderRadius: BorderRadius.circular(RuviaRadius.sm),
                ),
                child: Wrap(
                  crossAxisAlignment: WrapCrossAlignment.center,
                  spacing: RuviaSpacing.space1,
                  children: [
                    _Link(name: "OpenFreeMap", url: RuviaMapAttribution.openFreeMap, style: style),
                    Text("©", style: style),
                    _Link(name: "OpenMapTiles", url: RuviaMapAttribution.openMapTiles, style: style),
                    Text(l10n.mapAttributionDataFrom, style: style),
                    _Link(name: "OpenStreetMap", url: RuviaMapAttribution.openStreetMap, style: style),
                  ],
                ),
              ),
            ),
          Material(
            key: const Key("mapAttributionButton"),
            color: colors.surface,
            shape: CircleBorder(side: BorderSide(color: colors.line)),
            clipBehavior: Clip.antiAlias,
            child: IconButton(
              icon: const Icon(Icons.info_outline),
              iconSize: RuviaSize.iconSmall,
              color: colors.inkMuted,
              padding: EdgeInsets.zero,
              constraints: const BoxConstraints.tightFor(width: RuviaSpacing.space8, height: RuviaSpacing.space8),
              tooltip: _open ? l10n.mapAttributionHide : l10n.mapAttributionShow,
              onPressed: () => setState(() => _open = !_open),
            ),
          ),
        ],
      ),
    );
  }
}

/// A name of the credit that opens its page.
class _Link extends StatelessWidget {
  final String name;
  final Uri url;
  final TextStyle? style;

  const _Link({required this.name, required this.url, required this.style});

  @override
  Widget build(BuildContext context) {
    return Semantics(
      link: true,
      child: RuviaFocusRing(
        borderRadius: BorderRadius.circular(RuviaRadius.sm),
        child: InkWell(
          onTap: () => RuviaMapAttribution.debugOpenLink(url),
          borderRadius: BorderRadius.circular(RuviaRadius.sm),
          child: Text(name, style: style?.copyWith(decoration: TextDecoration.underline)),
        ),
      ),
    );
  }
}
