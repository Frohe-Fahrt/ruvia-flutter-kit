import "package:flutter/widgets.dart";
import "package:ruvia_kit/l10n/ruvia_kit_localizations.dart";

/// A kind of legal text an installation publishes, in the order the apps list them.
enum LegalTextKind {
  imprint("IMPRINT"),
  privacyNotice("PRIVACY_NOTICE"),
  conditionsOfCarriage("CONDITIONS_OF_CARRIAGE"),
  accessibilityStatement("ACCESSIBILITY_STATEMENT"),
  undefined("UNDEFINED");

  final String label;

  const LegalTextKind(this.label);

  String getName(BuildContext context) {
    final l10n = RuviaKitLocalizations.of(context)!;

    return switch (this) {
      imprint => l10n.legalTextImprint,
      privacyNotice => l10n.legalTextPrivacyNotice,
      conditionsOfCarriage => l10n.legalTextConditionsOfCarriage,
      accessibilityStatement => l10n.legalTextAccessibilityStatement,
      undefined => l10n.legalTextUndefined,
    };
  }

  static LegalTextKind fromString(String label) {
    return LegalTextKind.values.firstWhere((kind) => kind.label == label, orElse: () => LegalTextKind.undefined);
  }
}
