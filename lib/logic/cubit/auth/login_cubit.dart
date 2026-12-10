import "package:bloc/bloc.dart";
import "package:equatable/equatable.dart";
import "package:ruvia_kit/logic/cubit/ruvia_main_cubit.dart";
import "package:ruvia_kit/logic/exceptions.dart";
import "package:ruvia_kit/logic/models/enums/sign_in_error_type.dart";

part "login_state.dart";

/// The first step of sign-in: the email address, and a code sent to it.
class LoginCubit extends Cubit<LoginState> {
  final RuviaMainCubit mainCubit;

  LoginCubit({required this.mainCubit}) : super(const LoginState());

  /// Sends a sign-in code to [email]; true once it is on its way.
  Future<bool> requestSignInCode(String email) async {
    // A code is on its way: a second tap or the keyboard's done key must not send another.
    if (state.loadingId == "requestingCode") return false;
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

  /// Hides the error under the field once the user edits it.
  void clearError() {
    if (state.errorType == null) return;
    emit(state.copyWith(clearErrorType: true));
  }
}
