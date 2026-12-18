import "package:flutter/material.dart";
import "package:flutter/services.dart";
import "package:flutter_bloc/flutter_bloc.dart";
import "package:ruvia_kit/config/ruvia_dimensions.dart";
import "package:ruvia_kit/config/ruvia_text_styles.dart";
import "package:ruvia_kit/l10n/ruvia_kit_localizations.dart";
import "package:ruvia_kit/logic/cubit/auth/one_time_password_cubit.dart";
import "package:ruvia_kit/presentation/components/auth/auth_step_layout.dart";
import "package:ruvia_kit/presentation/components/email_line_breaks.dart";
import "package:ruvia_kit/presentation/components/ruvia_button.dart";
import "package:ruvia_kit/presentation/components/ruvia_field.dart";

/// The second step of sign-in: the code from the email.
///
/// The app provides [OneTimePasswordCubit] above it, set up by the `LoginScreen`. Once
/// signed in, the screen calls [onSignedIn]; [onChangeEmail] goes back to the email.
class OneTimePasswordScreen extends StatefulWidget {
  final Function() onSignedIn;
  final Function() onChangeEmail;

  const OneTimePasswordScreen({super.key, required this.onSignedIn, required this.onChangeEmail});

  static const int codeLength = 6;

  @override
  State<OneTimePasswordScreen> createState() => _OneTimePasswordScreenState();
}

class _OneTimePasswordScreenState extends State<OneTimePasswordScreen> {
  final _formKey = GlobalKey<FormState>();
  final _codeController = TextEditingController();

  @override
  void dispose() {
    _codeController.dispose();
    super.dispose();
  }

  Future<void> _signIn() async {
    if (!_formKey.currentState!.validate()) return;

    final signedIn = await context.read<OneTimePasswordCubit>().signIn(_codeController.text);
    if (!signedIn || !mounted) return;

    widget.onSignedIn();
  }

  void _onCodeChanged(String code) {
    context.read<OneTimePasswordCubit>().clearError();
    if (code.length == OneTimePasswordScreen.codeLength) _signIn();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = RuviaKitLocalizations.of(context)!;

    return BlocConsumer<OneTimePasswordCubit, OneTimePasswordState>(
      listenWhen: (previous, current) => current.codeExpiresAt != null && previous.codeExpiresAt != current.codeExpiresAt,
      // A new code starts the step afresh: an empty field, and no call for six digits
      // left over from the last one.
      listener: (context, oneTimePasswordState) {
        _codeController.clear();
        _formKey.currentState?.reset();
      },
      // Once signed in the step is cleared; the screen keeps its last look while the app moves on.
      buildWhen: (previous, current) => current.codeExpiresAt != null,
      builder: (context, oneTimePasswordState) {
        final codeExpiresAt = oneTimePasswordState.codeExpiresAt;
        if (codeExpiresAt == null) return const Scaffold();

        final validUntil = MaterialLocalizations.of(context).formatTimeOfDay(TimeOfDay.fromDateTime(codeExpiresAt), alwaysUse24HourFormat: true);
        final errorType = oneTimePasswordState.errorType;
        final errorMessage = errorType?.getMessage(context, retryAfter: oneTimePasswordState.retryAfter);

        return Form(
          key: _formKey,
          child: AutofillGroup(
            child: AuthStepLayout(
              title: l10n.signInCodeTitle,
              intro: l10n.signInCodeIntro(emailBreakingOnlyBeforeAt(oneTimePasswordState.email), validUntil),
              introSemanticsLabel: l10n.signInCodeIntro(oneTimePasswordState.email, validUntil),
              field: RuviaField(
                key: const Key("oneTimePasswordCodeField"),
                label: l10n.signInCodeLabel,
                controller: _codeController,
                errorText: errorType?.concernsField == true ? errorMessage : null,
                helperText: oneTimePasswordState.codeResent ? l10n.signInCodeResent : null,
                style: RuviaTextStyles.of(context).number.copyWith(letterSpacing: RuviaSpacing.space2),
                keyboardType: TextInputType.number,
                textInputAction: TextInputAction.done,
                autofillHints: const [AutofillHints.oneTimeCode],
                autocorrect: false,
                autofocus: true,
                inputFormatters: [FilteringTextInputFormatter.digitsOnly, LengthLimitingTextInputFormatter(OneTimePasswordScreen.codeLength)],
                validator: (code) => code?.length == OneTimePasswordScreen.codeLength ? null : l10n.signInIncompleteCode,
                onChanged: _onCodeChanged,
                onSubmitted: (_) => _signIn(),
              ),
              alert: errorType?.concernsField == false ? errorMessage : null,
              actions: [
                RuviaButton.primary(
                  key: const Key("oneTimePasswordSubmitButton"),
                  label: l10n.signInSubmit,
                  loading: oneTimePasswordState.loadingId == "signingIn",
                  onPressed: _signIn,
                ),
                RuviaButton.ghost(
                  key: const Key("oneTimePasswordResendCodeButton"),
                  label: l10n.signInResendCode,
                  loading: oneTimePasswordState.loadingId == "resendingCode",
                  onPressed: () => context.read<OneTimePasswordCubit>().resendCode(),
                ),
                RuviaButton.ghost(key: const Key("oneTimePasswordChangeEmailButton"), label: l10n.signInChangeEmail, onPressed: widget.onChangeEmail),
              ],
            ),
          ),
        );
      },
    );
  }
}
