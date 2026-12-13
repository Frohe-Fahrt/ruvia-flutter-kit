import "package:bloc/bloc.dart";
import "package:equatable/equatable.dart";
import "package:ruvia_kit/logic/cubit/auth/sign_in_completion.dart";
import "package:ruvia_kit/logic/cubit/ruvia_main_cubit.dart";
import "package:ruvia_kit/logic/exceptions.dart";
import "package:ruvia_kit/logic/models/enums/sign_in_error_type.dart";

part "login_state.dart";

/// The first step of sign-in: the email address, and a code sent to it. A driver may
/// instead sign in here at once with a username and a password, which starts the
/// session, loads who signed in into the `ViewerCubit` and marks the app signed in.
class LoginCubit extends Cubit<LoginState> with SignInCompletion<LoginState> {
  @override
  final RuviaMainCubit mainCubit;

  LoginCubit({required this.mainCubit}) : super(const LoginState());

  /// Sends a sign-in code to [email]; true once it is on its way.
  Future<bool> requestSignInCode(String email) async {
    if (_busy) return false;
    emit(state.copyWith(loadingId: "requestingCode", clearErrorType: true));
    try {
      final codeExpiresAt = await mainCubit.authRepo.requestSignInCode(email);
      emit(state.copyWith(loadingId: "", email: email.trim(), codeExpiresAt: codeExpiresAt));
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

  /// Signs in with the [username] and [password] the control centre gave; true once the
  /// app is signed in.
  Future<bool> signInWithPassword({required String username, required String password}) async {
    if (_busy) return false;
    emit(state.copyWith(loadingId: "signingIn", clearErrorType: true));
    try {
      final session = await mainCubit.authRepo.signInWithPassword(username: username, password: password);
      await mainCubit.authRepo.graphqlService.startSession(session);
    } on InvalidCredentialsError {
      emit(state.copyWith(loadingId: "", errorType: SignInErrorType.invalidCredentials));
      return false;
    } on TooManyRequestsError catch (error) {
      emit(state.copyWith(loadingId: "", errorType: SignInErrorType.passwordLocked, retryAfter: error.retryAfter));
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

    await completeSignIn();
    emit(state.copyWith(loadingId: ""));
    return true;
  }

  /// Chooses between a code by email and a username with a password, and hides the
  /// error of the other way.
  void updateUsesPassword({required bool value}) {
    emit(state.copyWith(usesPassword: value, clearErrorType: true));
  }

  /// Hides the error under the field once the user edits it.
  void clearError() {
    if (state.errorType == null) return;
    emit(state.copyWith(clearErrorType: true));
  }

  // A code is on its way or a password is being checked: a second tap or the keyboard's
  // done key must not send another request.
  bool get _busy => const {"requestingCode", "signingIn"}.contains(state.loadingId);
}
