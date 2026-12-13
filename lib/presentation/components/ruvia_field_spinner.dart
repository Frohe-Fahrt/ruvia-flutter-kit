import "package:flutter/material.dart";
import "package:ruvia_kit/l10n/ruvia_kit_localizations.dart";
import "package:ruvia_kit/presentation/components/spinner.dart";

/// The spinner at the end of a field while what it asked for loads, such as what a
/// search finds: an inline spinner, centred in the room a field keeps for an icon, and
/// named for a screen reader.
class RuviaFieldSpinner extends StatelessWidget {
  const RuviaFieldSpinner({super.key});

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: RuviaKitLocalizations.of(context)!.fieldLoading,
      child: const Center(widthFactor: 1, heightFactor: 1, child: Spinner.inline()),
    );
  }
}
