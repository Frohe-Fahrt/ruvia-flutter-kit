import "package:flutter/widgets.dart";
import "package:ruvia_kit/l10n/ruvia_kit_localizations.dart";

/// What a stop place is: a stop with a sign, or a virtual stop, a place to stop without
/// one, such as a street corner.
enum StopPlaceKind {
  stop("STOP"),
  virtualStop("VIRTUAL_STOP"),
  undefined("UNDEFINED");

  final String label;

  const StopPlaceKind(this.label);

  String getName(BuildContext context) {
    final l10n = RuviaKitLocalizations.of(context)!;

    return switch (this) {
      stop => l10n.stopPlaceKindStop,
      virtualStop => l10n.stopPlaceKindVirtualStop,
      undefined => l10n.stopPlaceKindUndefined,
    };
  }

  static StopPlaceKind fromString(String label) {
    return StopPlaceKind.values.firstWhere((kind) => kind.label == label, orElse: () => StopPlaceKind.undefined);
  }
}
