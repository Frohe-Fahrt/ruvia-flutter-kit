import "package:ruvia_kit/logic/models/ruvia_place.dart";

/// The address lookups a `RuviaAddressField` and a `RuviaPlacePicker` make. An app
/// implements it with a repo of its own, against the operations of its API, and
/// rethrows the API's errors as they come.
abstract interface class RuviaAddressSearch {
  /// The places that match [text], typed so far, best first; empty when none does.
  Future<List<RuviaPlace>> addressSuggestions(String text);

  /// The address nearest to a point, with its own coordinates. Throws
  /// `OutsideAreaError` when no address is near.
  Future<RuviaPlace> addressAt(double latitude, double longitude);
}
