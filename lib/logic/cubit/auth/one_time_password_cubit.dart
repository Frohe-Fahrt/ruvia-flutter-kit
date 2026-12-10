import "package:bloc/bloc.dart";
import "package:equatable/equatable.dart";
import "package:ruvia_kit/logic/cubit/ruvia_main_cubit.dart";
import "package:ruvia_kit/logic/exceptions.dart";
import "package:ruvia_kit/logic/models/enums/sign_in_error_type.dart";

part "one_time_password_state.dart";

/// The second step of sign-in: the code from the email. Signing in starts the session,
/// loads who signed in into the `ViewerCubit` and marks the app signed in.
class OneTimePasswordCubit extends Cubit<OneTimePasswordState> {
  final RuviaMainCubit mainCubit;

  OneTimePasswordCubit({required this.mainCubit}) : super(const OneTimePasswordState());

  /// Starts the step for the code sent to [email], valid until [codeExpiresAt].
  void init({required String email, required DateTime codeExpiresAt}) {
    emit(OneTimePasswordState(email: email, codeExpiresAt: codeExpiresAt));
  }

  /// Sends a new code to the same email.
  Future<bool> resendCode() async {
    if (_busy) return false;
    emit(state.copyWith(loadingId: "resendingCode", clearErrorType: true, codeResent: false));
    try {
      final codeExpiresAt = await mainCubit.authRepo.requestSignInCode(state.email);
      emit(state.copyWith(loadingId: "", codeExpiresAt: codeExpiresAt, codeResent: true));
      return true;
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

  /// Signs in with [code]; true once the app is signed in.
  Future<bool> signIn(String code) async {
    if (_busy) return false;
    emit(state.copyWith(loadingId: "signingIn", clearErrorType: true));
    try {
      final session = await mainCubit.authRepo.signIn(email: state.email, code: code);
      await mainCubit.authRepo.graphqlService.startSession(session);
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

    await _loadViewer();
    await mainCubit.updateAuthenticated(value: true);
    // The code is used up: without a new one, the step cannot be opened again.
    emit(const OneTimePasswordState());
    return true;
  }

  /// Hides the error under the field once the user edits it.
  void clearError() {
    if (state.errorType == null) return;
    emit(state.copyWith(clearErrorType: true));
  }

  // The session has started, so the user is signed in even when who they are cannot
  // be loaded yet: without a network the app loads the viewer later.
  Future<void> _loadViewer() async {
    try {
      final viewer = await mainCubit.viewerRepo.me();
      mainCubit.viewerCubit.updateViewer(viewer: viewer);
    } on NetworkError {
      return;
    } catch (error, stacktrace) {
      // ignore: invalid_use_of_protected_member
      Bloc.observer.onError(this, error, stacktrace);
    }
  }

  // A code is on its way or being checked: a second tap or the keyboard's done key
  // must not send another request.
  bool get _busy => const {"resendingCode", "signingIn"}.contains(state.loadingId);
}
