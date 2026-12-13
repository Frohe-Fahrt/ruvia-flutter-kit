part of "legal_texts_cubit.dart";

class LegalTextsState extends Equatable {
  final List<LegalText> legalTexts;

  /// Whether the texts were loaded once; until then an empty list says nothing.
  final bool loaded;
  final String loadingId;

  const LegalTextsState({this.legalTexts = const [], this.loaded = false, this.loadingId = ""});

  /// The current text of [kind], or null while it is not published.
  LegalText? textOf(LegalTextKind kind) {
    for (final legalText in legalTexts) {
      if (legalText.kind == kind) return legalText;
    }
    return null;
  }

  LegalTextsState copyWith({List<LegalText>? legalTexts, bool? loaded, String? loadingId}) {
    return LegalTextsState(legalTexts: legalTexts ?? this.legalTexts, loaded: loaded ?? this.loaded, loadingId: loadingId ?? this.loadingId);
  }

  @override
  List<Object?> get props => [legalTexts, loaded, loadingId];
}
