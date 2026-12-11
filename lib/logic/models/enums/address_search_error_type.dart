import "package:flutter/widgets.dart";
import "package:ruvia_kit/l10n/ruvia_kit_localizations.dart";
import "package:ruvia_kit/logic/exceptions.dart";

/// Why an address lookup found nothing, for the field or the map to say.
enum AddressSearchErrorType {
  /// The lookup got no answer.
  noConnection,

  /// The address search behind the API did not answer.
  unavailable,

  /// No address is near the point on the map.
  outsideArea,

  /// The API refused the lookup for another reason.
  failed;

  static AddressSearchErrorType of(RuviaApiError error) {
    return switch (error) {
      NetworkError() => noConnection,
      ServiceUnavailableError() => unavailable,
      OutsideAreaError() => outsideArea,
      _ => failed,
    };
  }

  String getMessage(BuildContext context) {
    final l10n = RuviaKitLocalizations.of(context)!;

    return switch (this) {
      noConnection => l10n.addressSearchNoConnection,
      unavailable => l10n.addressSearchUnavailable,
      outsideArea => l10n.addressSearchOutsideArea,
      failed => l10n.addressSearchFailed,
    };
  }
}
