import "package:flutter/material.dart";
import "package:flutter/services.dart";
import "package:flutter_bloc/flutter_bloc.dart";
import "package:ruvia_kit/l10n/ruvia_kit_localizations.dart";
import "package:ruvia_kit/logic/cubit/auth/login_cubit.dart";
import "package:ruvia_kit/logic/cubit/auth/one_time_password_cubit.dart";
import "package:ruvia_kit/presentation/components/auth/auth_step_layout.dart";
import "package:ruvia_kit/presentation/components/ruvia_button.dart";
import "package:ruvia_kit/presentation/components/ruvia_field.dart";

/// The first step of sign-in: the email address.
///
/// The app provides [LoginCubit] and [OneTimePasswordCubit] above it. Once a code is on
/// its way, the screen sets up the [OneTimePasswordCubit] and calls [onCodeSent], where
/// the app opens its route of the `OneTimePasswordScreen`.
class LoginScreen extends StatefulWidget {
  final Function() onCodeSent;

  /// Says that the last session ended without the user signing out.
  final bool sessionExpired;

  const LoginScreen({super.key, required this.onCodeSent, this.sessionExpired = false});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _formKey = GlobalKey<FormState>();
  final _emailController = TextEditingController();

  @override
  void initState() {
    super.initState();
    _emailController.text = context.read<LoginCubit>().state.email;
  }

  @override
  void dispose() {
    _emailController.dispose();
    super.dispose();
  }

  Future<void> _requestSignInCode() async {
    if (!_formKey.currentState!.validate()) return;
    TextInput.finishAutofillContext();
    final loginCubit = context.read<LoginCubit>();

    final codeSent = await loginCubit.requestSignInCode(_emailController.text);
    if (!codeSent || !mounted) return;

    context.read<OneTimePasswordCubit>().init(email: loginCubit.state.email, codeExpiresAt: loginCubit.state.codeExpiresAt!);
    widget.onCodeSent();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = RuviaKitLocalizations.of(context)!;

    return BlocBuilder<LoginCubit, LoginState>(
      builder: (context, loginState) {
        return Form(
          key: _formKey,
          child: AutofillGroup(
            child: AuthStepLayout(
              title: l10n.signInEmailTitle,
              intro: l10n.signInEmailIntro,
              notice: widget.sessionExpired ? l10n.signInSessionExpired : null,
              field: RuviaField(
                key: const Key("loginEmailField"),
                label: l10n.signInEmailLabel,
                controller: _emailController,
                errorText: loginState.errorType?.getMessage(context, retryAfter: loginState.retryAfter),
                keyboardType: TextInputType.emailAddress,
                textInputAction: TextInputAction.done,
                autofillHints: const [AutofillHints.email],
                autocorrect: false,
                validator: (email) => _looksLikeEmail(email) ? null : l10n.signInInvalidEmail,
                onChanged: (_) => context.read<LoginCubit>().clearError(),
                onSubmitted: (_) => _requestSignInCode(),
              ),
              actions: [
                RuviaButton.primary(
                  key: const Key("loginSendCodeButton"),
                  label: l10n.signInSendCode,
                  loading: loginState.loadingId == "requestingCode",
                  onPressed: _requestSignInCode,
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  static bool _looksLikeEmail(String? email) {
    final parts = (email ?? "").trim().split("@");
    return parts.length == 2 && parts.first.isNotEmpty && parts.last.contains(".");
  }
}
