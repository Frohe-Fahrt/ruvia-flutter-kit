import "package:flutter/widgets.dart";
import "package:ruvia_kit/l10n/ruvia_kit_localizations.dart";

/// What an organisation is to its tenant.
enum OrganisationKind {
  authority("AUTHORITY"),
  operator("OPERATOR"),
  undefined("UNDEFINED");

  final String label;

  const OrganisationKind(this.label);

  String getName(BuildContext context) {
    final l10n = RuviaKitLocalizations.of(context)!;

    return switch (this) {
      authority => l10n.organisationKindAuthority,
      operator => l10n.organisationKindOperator,
      undefined => l10n.organisationKindUndefined,
    };
  }

  static OrganisationKind fromString(String label) {
    return OrganisationKind.values.firstWhere((kind) => kind.label == label, orElse: () => OrganisationKind.undefined);
  }
}
