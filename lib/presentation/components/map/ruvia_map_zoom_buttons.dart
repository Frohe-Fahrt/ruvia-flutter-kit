import "package:flutter/foundation.dart";
import "package:flutter/material.dart";
import "package:ruvia_kit/config/ruvia_colors.dart";
import "package:ruvia_kit/config/ruvia_dimensions.dart";
import "package:ruvia_kit/l10n/ruvia_kit_localizations.dart";
import "package:ruvia_kit/presentation/components/map/ruvia_map_click_shield.dart";

/// The zoom buttons in the top right corner of the kit's maps. Their clicks stay their
/// own: in a browser the map below does not get them too, so a click on a button of
/// `RuviaAreaSketchMap` sets no point. In an app Flutter keeps them from the map itself.
class RuviaMapZoomButtons extends StatelessWidget {
  /// Whether the buttons run in a browser; tests set it to see the web's buttons.
  @visibleForTesting
  static bool debugRunsOnWeb = kIsWeb;

  final VoidCallback onZoomIn;
  final VoidCallback onZoomOut;

  const RuviaMapZoomButtons({super.key, required this.onZoomIn, required this.onZoomOut});

  @override
  Widget build(BuildContext context) {
    final colors = RuviaColors.of(context);
    final l10n = RuviaKitLocalizations.of(context)!;

    return RuviaMapClickShield(
      intercepting: RuviaMapZoomButtons.debugRunsOnWeb,
      child: Material(
        color: colors.surface,
        shape: RoundedRectangleBorder(
          side: BorderSide(color: colors.line),
          borderRadius: BorderRadius.circular(RuviaRadius.sm),
        ),
        clipBehavior: Clip.antiAlias,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            IconButton(icon: const Icon(Icons.add), color: colors.ink, tooltip: l10n.mapZoomIn, onPressed: onZoomIn),
            SizedBox(
              width: RuviaSize.controlSmall,
              child: Divider(height: 1, thickness: 1, color: colors.line),
            ),
            IconButton(icon: const Icon(Icons.remove), color: colors.ink, tooltip: l10n.mapZoomOut, onPressed: onZoomOut),
          ],
        ),
      ),
    );
  }
}
