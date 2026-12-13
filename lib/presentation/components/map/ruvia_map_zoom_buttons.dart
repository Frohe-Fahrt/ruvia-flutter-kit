import "package:flutter/material.dart";
import "package:ruvia_kit/config/ruvia_colors.dart";
import "package:ruvia_kit/config/ruvia_dimensions.dart";
import "package:ruvia_kit/l10n/ruvia_kit_localizations.dart";

/// The zoom buttons in the top right corner of the kit's maps.
class RuviaMapZoomButtons extends StatelessWidget {
  final VoidCallback onZoomIn;
  final VoidCallback onZoomOut;

  const RuviaMapZoomButtons({super.key, required this.onZoomIn, required this.onZoomOut});

  @override
  Widget build(BuildContext context) {
    final colors = RuviaColors.of(context);
    final l10n = RuviaKitLocalizations.of(context)!;

    return Material(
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
    );
  }
}
