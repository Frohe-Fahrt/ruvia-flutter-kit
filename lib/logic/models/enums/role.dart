import "package:flutter/widgets.dart";
import "package:ruvia_kit/l10n/ruvia_kit_localizations.dart";

/// What a user may do in RUVIA. A passenger has no role.
enum Role {
  platformAdmin("PLATFORM_ADMIN"),
  admin("ADMIN"),
  dispatcher("DISPATCHER"),
  driver("DRIVER"),
  undefined("UNDEFINED");

  final String label;

  const Role(this.label);

  String getName(BuildContext context) {
    final l10n = RuviaKitLocalizations.of(context)!;

    return switch (this) {
      platformAdmin => l10n.rolePlatformAdmin,
      admin => l10n.roleAdmin,
      dispatcher => l10n.roleDispatcher,
      driver => l10n.roleDriver,
      undefined => l10n.roleUndefined,
    };
  }

  static Role fromString(String label) {
    return Role.values.firstWhere((role) => role.label == label, orElse: () => Role.undefined);
  }
}
