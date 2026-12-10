import "package:flutter/widgets.dart";
import "package:ruvia_kit/l10n/ruvia_kit_localizations.dart";

/// The role a membership gives in its organisation.
enum Role {
  dispatcher("DISPATCHER"),
  operatorAdmin("OPERATOR_ADMIN"),
  driver("DRIVER"),
  undefined("UNDEFINED");

  final String label;

  const Role(this.label);

  String getName(BuildContext context) {
    final l10n = RuviaKitLocalizations.of(context)!;

    return switch (this) {
      dispatcher => l10n.roleDispatcher,
      operatorAdmin => l10n.roleOperatorAdmin,
      driver => l10n.roleDriver,
      undefined => l10n.roleUndefined,
    };
  }

  static Role fromString(String label) {
    return Role.values.firstWhere((role) => role.label == label, orElse: () => Role.undefined);
  }
}
