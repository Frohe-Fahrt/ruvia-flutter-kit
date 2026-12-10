import "package:flutter/material.dart";
import "package:flutter/services.dart";
import "package:flutter_bloc/flutter_bloc.dart";
import "package:keyboard_dismisser/keyboard_dismisser.dart";
import "package:ruvia_kit/config/ruvia_colors.dart";
import "package:ruvia_kit/config/ruvia_dimensions.dart";
import "package:ruvia_kit/config/ruvia_text_styles.dart";
import "package:ruvia_kit/l10n/ruvia_kit_localizations.dart";
import "package:ruvia_kit/logic/cubit/sign_in/sign_in_cubit.dart";
import "package:ruvia_kit/logic/models/enums/sign_in_error_type.dart";
import "package:ruvia_kit/presentation/components/ruvia_button.dart";
import "package:ruvia_kit/presentation/components/ruvia_field.dart";
import "package:ruvia_kit/presentation/components/ruvia_logo.dart";

/// Sign-in by email code, in two steps: the email, then the code sent to it.
///
/// The app provides [SignInCubit] above this screen and routes on
/// `SignInState.signedIn`; the screen itself never navigates.
class SignInScreen extends StatefulWidget {
  const SignInScreen({super.key});

  static const int codeLength = 6;

  @override
  State<SignInScreen> createState() => _SignInScreenState();
}

class _SignInScreenState extends State<SignInScreen> {
  final _emailFormKey = GlobalKey<FormState>();
  final _codeFormKey = GlobalKey<FormState>();
  final _emailController = TextEditingController();
  final _codeController = TextEditingController();

  @override
  void initState() {
    super.initState();
    _emailController.text = context.read<SignInCubit>().state.email;
  }

  @override
  void dispose() {
    _emailController.dispose();
    _codeController.dispose();
    super.dispose();
  }

  void _requestCode() {
    if (!_emailFormKey.currentState!.validate()) return;
    TextInput.finishAutofillContext();
    context.read<SignInCubit>().requestCode(_emailController.text);
  }

  void _signIn() {
    if (!_codeFormKey.currentState!.validate()) return;
    context.read<SignInCubit>().signIn(_codeController.text);
  }

  void _onCodeChanged(String code) {
    context.read<SignInCubit>().clearError();
    if (code.length == SignInScreen.codeLength) _signIn();
  }

  @override
  Widget build(BuildContext context) {
    return BlocConsumer<SignInCubit, SignInState>(
      listenWhen: (previous, current) => previous.codeExpiresAt != current.codeExpiresAt,
      // A new code starts the step afresh: an empty field, and no call for six digits
      // left over from the last one.
      listener: (context, signInState) {
        _codeController.clear();
        _codeFormKey.currentState?.reset();
      },
      builder: (context, signInState) {
        final entersCode = signInState.codeExpiresAt != null;

        return PopScope(
          canPop: !entersCode,
          onPopInvokedWithResult: (didPop, result) {
            if (!didPop) context.read<SignInCubit>().changeEmail();
          },
          child: Scaffold(
            body: KeyboardDismisser(
              child: SafeArea(
                child: Align(
                  alignment: Alignment.topCenter,
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: RuviaSize.contentMaxWidth),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: RuviaSpacing.space4),
                      child: entersCode ? _buildCodeStep(signInState) : _buildEmailStep(signInState),
                    ),
                  ),
                ),
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _buildEmailStep(SignInState signInState) {
    final l10n = RuviaKitLocalizations.of(context)!;

    return Form(
      key: _emailFormKey,
      child: AutofillGroup(
        child: _StepLayout(
          title: l10n.signInEmailTitle,
          intro: l10n.signInEmailIntro,
          notice: signInState.errorType == SignInErrorType.sessionExpired ? l10n.signInSessionExpired : null,
          field: RuviaField(
            key: const Key("signInEmailField"),
            label: l10n.signInEmailLabel,
            controller: _emailController,
            errorText: _errorText(signInState, l10n),
            keyboardType: TextInputType.emailAddress,
            textInputAction: TextInputAction.done,
            autofillHints: const [AutofillHints.email],
            autocorrect: false,
            validator: (email) => _looksLikeEmail(email) ? null : l10n.signInInvalidEmail,
            onChanged: (_) => context.read<SignInCubit>().clearError(),
            onSubmitted: (_) => _requestCode(),
          ),
          actions: [
            SizedBox(
              width: double.infinity,
              child: RuviaButton.primary(
                key: const Key("signInSendCodeButton"),
                label: l10n.signInSendCode,
                loading: signInState.loadingId == "requestingCode",
                onPressed: _requestCode,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildCodeStep(SignInState signInState) {
    final l10n = RuviaKitLocalizations.of(context)!;
    final validUntil = MaterialLocalizations.of(context).formatTimeOfDay(TimeOfDay.fromDateTime(signInState.codeExpiresAt!), alwaysUse24HourFormat: true);

    return Form(
      key: _codeFormKey,
      child: AutofillGroup(
        child: _StepLayout(
          title: l10n.signInCodeTitle,
          intro: l10n.signInCodeIntro(signInState.email, validUntil),
          field: RuviaField(
            key: const Key("signInCodeField"),
            label: l10n.signInCodeLabel,
            controller: _codeController,
            errorText: _errorText(signInState, l10n),
            helperText: signInState.codeResent ? l10n.signInCodeResent : null,
            style: RuviaTextStyles.of(context).number.copyWith(letterSpacing: RuviaSpacing.space2),
            keyboardType: TextInputType.number,
            textInputAction: TextInputAction.done,
            autofillHints: const [AutofillHints.oneTimeCode],
            autocorrect: false,
            autofocus: true,
            inputFormatters: [FilteringTextInputFormatter.digitsOnly, LengthLimitingTextInputFormatter(SignInScreen.codeLength)],
            validator: (code) => code?.length == SignInScreen.codeLength ? null : l10n.signInIncompleteCode,
            onChanged: _onCodeChanged,
            onSubmitted: (_) => _signIn(),
          ),
          actions: [
            SizedBox(
              width: double.infinity,
              child: RuviaButton.primary(
                key: const Key("signInSubmitButton"),
                label: l10n.signInSubmit,
                loading: signInState.loadingId == "signingIn",
                onPressed: _signIn,
              ),
            ),
            SizedBox(
              width: double.infinity,
              child: RuviaButton.ghost(
                key: const Key("signInResendCodeButton"),
                label: l10n.signInResendCode,
                loading: signInState.loadingId == "resendingCode",
                onPressed: () => context.read<SignInCubit>().resendCode(),
              ),
            ),
            SizedBox(
              width: double.infinity,
              child: RuviaButton.ghost(
                key: const Key("signInChangeEmailButton"),
                label: l10n.signInChangeEmail,
                onPressed: () => context.read<SignInCubit>().changeEmail(),
              ),
            ),
          ],
        ),
      ),
    );
  }

  static bool _looksLikeEmail(String? email) {
    final parts = (email ?? "").trim().split("@");
    return parts.length == 2 && parts.first.isNotEmpty && parts.last.contains(".");
  }

  static String? _errorText(SignInState signInState, RuviaKitLocalizations l10n) {
    return switch (signInState.errorType) {
      SignInErrorType.invalidEmail => l10n.signInInvalidEmail,
      SignInErrorType.invalidCode => l10n.signInInvalidCode,
      SignInErrorType.tooManyRequests => l10n.signInTooManyRequests(((signInState.retryAfter ?? 60) / 60).ceil().clamp(1, 60)),
      SignInErrorType.emailNotSent => l10n.signInEmailNotSent,
      SignInErrorType.noConnection => l10n.signInNoConnection,
      SignInErrorType.sessionExpired || null => null,
    };
  }
}

/// One step: the logo, a title, what to do, the field, and the buttons at the bottom.
class _StepLayout extends StatelessWidget {
  final String title;
  final String intro;
  final String? notice;
  final Widget field;
  final List<Widget> actions;

  const _StepLayout({required this.title, required this.intro, required this.field, required this.actions, this.notice});

  @override
  Widget build(BuildContext context) {
    final colors = RuviaColors.of(context);
    final textTheme = Theme.of(context).textTheme;
    final notice = this.notice;
    final compact = MediaQuery.sizeOf(context).width < RuviaSize.compactWindowMaxWidth;

    // One scroll view for the content and the buttons. On a phone with room to spare
    // the buttons sit at the bottom; with the keyboard up they follow the field, so
    // nothing pinned covers the error below it. In a wider window they always follow
    // the field.
    return CustomScrollView(
      slivers: [
        SliverFillRemaining(
          hasScrollBody: false,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const SizedBox(height: RuviaSpacing.space8),
              const Align(alignment: Alignment.centerLeft, child: RuviaLogo(fontSize: 48)),
              const SizedBox(height: RuviaSpacing.space12),
              Text(title, style: textTheme.headlineSmall),
              const SizedBox(height: RuviaSpacing.space2),
              Text(intro, style: textTheme.bodyLarge?.copyWith(color: colors.inkMuted)),
              const SizedBox(height: RuviaSpacing.space6),
              if (notice != null) ...[
                DecoratedBox(
                  decoration: BoxDecoration(color: colors.goldSoft, borderRadius: BorderRadius.circular(RuviaRadius.md)),
                  child: Padding(
                    padding: const EdgeInsets.all(RuviaSpacing.space3),
                    child: Text(notice, style: textTheme.bodyMedium),
                  ),
                ),
                const SizedBox(height: RuviaSpacing.space4),
              ],
              field,
              if (compact) const Spacer(),
              const SizedBox(height: RuviaSpacing.space6),
              for (final action in actions) ...[action, const SizedBox(height: RuviaSpacing.space2)],
              const SizedBox(height: RuviaSpacing.space2),
            ],
          ),
        ),
      ],
    );
  }
}
