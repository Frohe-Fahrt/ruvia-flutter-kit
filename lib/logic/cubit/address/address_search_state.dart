part of "address_search_cubit.dart";

class AddressSearchState extends Equatable {
  final String loadingId;

  /// The text looked up, without the whitespace around it.
  final String text;

  /// The places the API suggested last; null until it has answered.
  final List<RuviaPlace>? suggestions;

  /// Why the last lookup failed.
  final AddressSearchErrorType? errorType;

  const AddressSearchState({this.loadingId = "", this.text = "", this.suggestions, this.errorType});

  AddressSearchState copyWith({String? loadingId, String? text, List<RuviaPlace>? suggestions, AddressSearchErrorType? errorType}) {
    return AddressSearchState(
      loadingId: loadingId ?? this.loadingId,
      text: text ?? this.text,
      suggestions: suggestions ?? this.suggestions,
      errorType: errorType ?? this.errorType,
    );
  }

  @override
  List<Object?> get props => [loadingId, text, suggestions, errorType];
}
