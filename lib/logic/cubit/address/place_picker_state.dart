part of "place_picker_cubit.dart";

class PlacePickerState extends Equatable {
  final String loadingId;

  /// The address under the pin, once found.
  final RuviaPlace? place;

  /// Why no address was found under the pin.
  final AddressSearchErrorType? errorType;

  /// Whether the map shows too much to point at one address.
  final bool needsZoom;

  const PlacePickerState({this.loadingId = "", this.place, this.errorType, this.needsZoom = false});

  @override
  List<Object?> get props => [loadingId, place, errorType, needsZoom];
}
