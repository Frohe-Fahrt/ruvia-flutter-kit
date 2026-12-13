import "package:bloc/bloc.dart";
import "package:equatable/equatable.dart";
import "package:ruvia_kit/logic/models/enums/legal_text_kind.dart";
import "package:ruvia_kit/logic/models/legal_text.dart";
import "package:ruvia_kit/logic/repos/legal_text_repo.dart";

part "legal_texts_state.dart";

/// The installation's current legal texts. A core cubit: the app provides it once, and
/// `RuviaLegalLinks` and `RuviaLegalTextScreen` read it, signed in or not.
class LegalTextsCubit extends Cubit<LegalTextsState> {
  final LegalTextRepo legalTextRepo;

  LegalTextsCubit({required this.legalTextRepo}) : super(const LegalTextsState());

  /// Loads the texts, unless they are loaded or loading.
  Future<void> init() async {
    if (state.loaded || state.loadingId == "legalTexts") return;
    await _load();
  }

  /// Loads the texts again, such as after the control centre published a new version.
  Future<void> refresh() => _load();

  Future<void> _load() async {
    emit(state.copyWith(loadingId: "legalTexts"));
    try {
      final legalTexts = await legalTextRepo.legalTexts();
      emit(state.copyWith(legalTexts: legalTexts, loaded: true, loadingId: ""));
    } catch (error, stacktrace) {
      emit(state.copyWith(loadingId: ""));
      // ignore: invalid_use_of_protected_member
      Bloc.observer.onError(this, error, stacktrace);
    }
  }
}
