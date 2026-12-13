import "package:bloc/bloc.dart";
import "package:equatable/equatable.dart";
import "package:ruvia_kit/logic/exceptions.dart";
import "package:ruvia_kit/logic/models/enums/address_search_error_type.dart";
import "package:ruvia_kit/logic/models/ruvia_place.dart";
import "package:ruvia_kit/logic/services/ruvia_address_search.dart";

part "place_picker_state.dart";

/// Finds the address under the pin of a `RuviaPlacePicker`, each time the map comes to
/// rest.
///
/// It takes the app's [search] in place of the app's `MainCubit`: the kit knows no
/// operation of the app's API.
class PlacePickerCubit extends Cubit<PlacePickerState> {
  final RuviaAddressSearch search;

  /// Counts the lookups, so that only the answer of the last one counts.
  int _lookUps = 0;

  /// The point of the last lookup, whose answer stands or is on its way.
  ({double latitude, double longitude})? _point;

  PlacePickerCubit({required this.search, RuviaPlace? start}) : super(PlacePickerState(place: start));

  /// Says that the map shows too much to point at one address; the place before goes,
  /// and an answer still on its way is dropped.
  void showFromAfar() {
    _lookUps++;
    _point = null;
    emit(const PlacePickerState(needsZoom: true));
  }

  /// Looks up the address nearest to the point; the place before goes at once.
  ///
  /// The point of the last lookup is not looked up again: the map also comes to rest
  /// when only its size changes, and a new lookup would change the text under the map,
  /// and so its size, over and over.
  Future<void> lookUp(double latitude, double longitude) async {
    final point = (latitude: latitude, longitude: longitude);
    if (point == _point) return;
    _point = point;
    final lookUp = ++_lookUps;
    emit(const PlacePickerState(loadingId: "lookingUpAddress"));
    try {
      final place = await search.addressAt(latitude, longitude);
      if (lookUp != _lookUps || isClosed) return;
      emit(PlacePickerState(place: place));
    } on RuviaApiError catch (error) {
      if (lookUp != _lookUps || isClosed) return;
      emit(PlacePickerState(errorType: AddressSearchErrorType.of(error)));
    } catch (error, stacktrace) {
      if (lookUp == _lookUps && !isClosed) emit(const PlacePickerState());
      // ignore: invalid_use_of_protected_member
      Bloc.observer.onError(this, error, stacktrace);
    }
  }
}
