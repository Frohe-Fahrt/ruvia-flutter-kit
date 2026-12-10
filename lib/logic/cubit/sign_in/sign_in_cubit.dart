import "dart:async";

import "package:bloc/bloc.dart";
import "package:equatable/equatable.dart";
import "package:ruvia_kit/logic/exceptions.dart";
import "package:ruvia_kit/logic/models/enums/sign_in_error_type.dart";
import "package:ruvia_kit/logic/models/session.dart";
import "package:ruvia_kit/logic/models/user.dart";
import "package:ruvia_kit/logic/repos/sign_in_repo.dart";

part "sign_in_state.dart";

/// The sign-in flow: an email, a code sent to it, a session. A core cubit: it takes
/// [SignInRepo] directly, and each app hands it to its `MainCubit`.
///
/// The app's router reads [SignInState.signedIn]; until [SignInState.sessionChecked]
/// it shows a splash.
class SignInCubit extends Cubit<SignInState> {
  final SignInRepo signInRepo;
  late final StreamSubscription<Session?> _sessionSubscription;

  SignInCubit({required this.signInRepo}) : super(const SignInState()) {
    _sessionSubscription = signInRepo.graphqlService.sessionChanges.listen(_onSessionChanged);
  }

  /// Looks for a stored session and, when there is one, loads who it belongs to.
  Future<void> init() async {
    emit(state.copyWith(loadingId: "restoringSession"));
    try {
      final session = await signInRepo.graphqlService.restoreSession();
      emit(state.copyWith(loadingId: "", sessionChecked: true, signedIn: session != null));
    } catch (error, stacktrace) {
      emit(state.copyWith(loadingId: "", sessionChecked: true));
      // ignore: invalid_use_of_protected_member
      Bloc.observer.onError(this, error, stacktrace);
    }

    if (state.signedIn) await loadUser();
  }

  /// Sends a sign-in code to [email] and moves on to entering it.
  Future<bool> requestCode(String email) => _requestCode(email.trim(), loadingId: "requestingCode", codeResent: false);

  /// Sends a new code to the same email.
  Future<bool> resendCode() => _requestCode(state.email, loadingId: "resendingCode", codeResent: true);

  /// Signs in with [code] and loads who signed in.
  Future<bool> signIn(String code) async {
    if (_busy) return false;
    emit(state.copyWith(loadingId: "signingIn", clearErrorType: true));
    try {
      final session = await signInRepo.signIn(email: state.email, code: code);
      await signInRepo.graphqlService.startSession(session);
      emit(state.copyWith(loadingId: "", sessionChecked: true, signedIn: true, clearCodeExpiresAt: true, codeResent: false));
    } on InvalidSignInCodeError {
      emit(state.copyWith(loadingId: "", errorType: SignInErrorType.invalidCode));
      return false;
    } on NetworkError {
      emit(state.copyWith(loadingId: "", errorType: SignInErrorType.noConnection));
      return false;
    } catch (error, stacktrace) {
      emit(state.copyWith(loadingId: ""));
      // ignore: invalid_use_of_protected_member
      Bloc.observer.onError(this, error, stacktrace);
      return false;
    }

    await loadUser();
    return true;
  }

  /// Loads who is signed in. Without a network the user stays signed in and the app
  /// can call this again later.
  Future<void> loadUser() async {
    emit(state.copyWith(loadingId: "loadingUser"));
    try {
      final user = await signInRepo.me();
      emit(state.copyWith(loadingId: "", user: user));
    } on SessionExpiredError {
      // The service ended the session, and [_onSessionChanged] signed out.
      emit(state.copyWith(loadingId: ""));
    } on UnauthenticatedError {
      // The user may no longer use this app, though the session was refreshed.
      await signInRepo.graphqlService.endSession();
    } on NetworkError {
      emit(state.copyWith(loadingId: ""));
    } catch (error, stacktrace) {
      emit(state.copyWith(loadingId: ""));
      // ignore: invalid_use_of_protected_member
      Bloc.observer.onError(this, error, stacktrace);
    }
  }

  /// Goes back from entering the code to entering the email.
  void changeEmail() {
    emit(state.copyWith(clearCodeExpiresAt: true, clearErrorType: true, codeResent: false));
  }

  /// Hides the error under the field once the user edits it.
  void clearError() {
    if (state.errorType == null) return;
    emit(state.copyWith(clearErrorType: true));
  }

  /// Signs out on the server, when it answers, and here in any case.
  Future<void> signOut() async {
    emit(state.copyWith(loadingId: "signingOut"));
    try {
      await signInRepo.signOut();
    } on RuviaApiError {
      // The server may be out of reach or the session over already: the session
      // ends on this device either way.
    }

    try {
      emit(const SignInState(sessionChecked: true));
      await signInRepo.graphqlService.endSession();
    } catch (error, stacktrace) {
      // ignore: invalid_use_of_protected_member
      Bloc.observer.onError(this, error, stacktrace);
    }
  }

  Future<bool> _requestCode(String email, {required String loadingId, required bool codeResent}) async {
    if (_busy) return false;
    emit(state.copyWith(loadingId: loadingId, clearErrorType: true, codeResent: false));
    try {
      final codeExpiresAt = await signInRepo.requestSignInCode(email: email);
      emit(state.copyWith(loadingId: "", email: email, codeExpiresAt: codeExpiresAt, codeResent: codeResent));
      return true;
    } on ValidationError {
      emit(state.copyWith(loadingId: "", errorType: SignInErrorType.invalidEmail));
      return false;
    } on TooManyRequestsError catch (error) {
      emit(state.copyWith(loadingId: "", errorType: SignInErrorType.tooManyRequests, retryAfter: error.retryAfter));
      return false;
    } on EmailDeliveryError {
      emit(state.copyWith(loadingId: "", errorType: SignInErrorType.emailNotSent));
      return false;
    } on NetworkError {
      emit(state.copyWith(loadingId: "", errorType: SignInErrorType.noConnection));
      return false;
    } catch (error, stacktrace) {
      emit(state.copyWith(loadingId: ""));
      // ignore: invalid_use_of_protected_member
      Bloc.observer.onError(this, error, stacktrace);
      return false;
    }
  }

  // A code is on its way or being checked: a second tap or the keyboard's done key
  // must not send another request.
  bool get _busy => const {"requestingCode", "resendingCode", "signingIn"}.contains(state.loadingId);

  void _onSessionChanged(Session? session) {
    if (session != null || !state.signedIn || state.loadingId == "signingOut") return;
    emit(const SignInState(sessionChecked: true, errorType: SignInErrorType.sessionExpired));
  }

  @override
  Future<void> close() async {
    await _sessionSubscription.cancel();
    return super.close();
  }
}
