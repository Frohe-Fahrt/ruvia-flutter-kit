import "package:flutter/widgets.dart";
import "package:ruvia_kit/l10n/ruvia_kit_localizations.dart";

/// A role across the whole platform, beside the roles of memberships.
enum PlatformRole {
  platformAdmin("PLATFORM_ADMIN"),
  undefined("UNDEFINED");

  final String label;

  const PlatformRole(this.label);

  String getName(BuildContext context) {
    final l10n = RuviaKitLocalizations.of(context)!;

    return switch (this) {
      platformAdmin => l10n.platformRolePlatformAdmin,
      undefined => l10n.platformRoleUndefined,
    };
  }

  static PlatformRole fromString(String label) {
    return PlatformRole.values.firstWhere((role) => role.label == label, orElse: () => PlatformRole.undefined);
  }
}
