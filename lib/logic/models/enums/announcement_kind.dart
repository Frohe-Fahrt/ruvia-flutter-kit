import "package:flutter/widgets.dart";
import "package:ruvia_kit/l10n/ruvia_kit_localizations.dart";

/// What an announcement tells passengers: news, or a restriction of the service.
enum AnnouncementKind {
  information("INFORMATION"),
  disruption("DISRUPTION"),
  undefined("UNDEFINED");

  final String label;

  const AnnouncementKind(this.label);

  /// The kinds a control centre writes, in the order a form offers them.
  static const List<AnnouncementKind> choices = [information, disruption];

  String getName(BuildContext context) {
    final l10n = RuviaKitLocalizations.of(context)!;

    return switch (this) {
      information => l10n.announcementKindInformation,
      disruption => l10n.announcementKindDisruption,
      undefined => l10n.announcementKindUndefined,
    };
  }

  static AnnouncementKind fromString(String label) {
    return AnnouncementKind.values.firstWhere((kind) => kind.label == label, orElse: () => AnnouncementKind.undefined);
  }
}
