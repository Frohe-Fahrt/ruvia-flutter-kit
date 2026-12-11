import "dart:async";

import "package:bloc/bloc.dart";
import "package:equatable/equatable.dart";
import "package:ruvia_kit/logic/exceptions.dart";
import "package:ruvia_kit/logic/models/enums/address_search_error_type.dart";
import "package:ruvia_kit/logic/models/ruvia_place.dart";
import "package:ruvia_kit/logic/services/ruvia_address_search.dart";

part "address_search_state.dart";

/// Looks up places while an address is typed into one `RuviaAddressField`.
///
/// It takes the app's [search] in place of the app's `MainCubit`: the kit knows no
/// operation of the app's API.
class AddressSearchCubit extends Cubit<AddressSearchState> {
  /// How long typing must pause before the API is asked.
  static const Duration typingPause = Duration(milliseconds: 300);

  /// The shortest text the API finds anything for, whitespace around it aside.
  static const int textMinLength = 3;

  final RuviaAddressSearch search;
  Timer? _typingTimer;

  AddressSearchCubit({required this.search}) : super(const AddressSearchState());

  /// Looks up [text], typed so far, once typing pauses. The suggestions for the text
  /// before stay meanwhile; text too short to look up drops them at once.
  void searchFor(String text) {
    _typingTimer?.cancel();
    final trimmedText = text.trim();
    if (trimmedText.length < textMinLength) {
      emit(AddressSearchState(text: trimmedText));
      return;
    }

    emit(AddressSearchState(loadingId: "searchingAddresses", text: trimmedText, suggestions: state.suggestions));
    _typingTimer = Timer(typingPause, () => _fetch(trimmedText));
  }

  /// Drops the suggestions, as once one is chosen or the field is left.
  void clear() {
    _typingTimer?.cancel();
    emit(const AddressSearchState());
  }

  Future<void> _fetch(String text) async {
    try {
      final suggestions = await search.addressSuggestions(text);
      if (!_asksFor(text)) return;
      emit(state.copyWith(loadingId: "", suggestions: suggestions));
    } on RuviaApiError catch (error) {
      if (!_asksFor(text)) return;
      emit(AddressSearchState(text: text, errorType: AddressSearchErrorType.of(error)));
    } catch (error, stacktrace) {
      if (_asksFor(text)) emit(state.copyWith(loadingId: ""));
      // ignore: invalid_use_of_protected_member
      Bloc.observer.onError(this, error, stacktrace);
    }
  }

  // An answer for a text that was changed meanwhile, or after the field was left, is
  // dropped.
  bool _asksFor(String text) => !isClosed && state.loadingId == "searchingAddresses" && state.text == text;

  @override
  Future<void> close() {
    _typingTimer?.cancel();
    return super.close();
  }
}
