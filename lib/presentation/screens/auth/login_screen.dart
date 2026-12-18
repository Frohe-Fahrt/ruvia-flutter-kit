import "package:flutter/material.dart";
import "package:flutter/services.dart";
import "package:flutter_bloc/flutter_bloc.dart";
import "package:ruvia_kit/config/ruvia_dimensions.dart";
import "package:ruvia_kit/l10n/ruvia_kit_localizations.dart";
import "package:ruvia_kit/logic/cubit/auth/login_cubit.dart";
import "package:ruvia_kit/logic/cubit/auth/one_time_password_cubit.dart";
import "package:ruvia_kit/presentation/components/auth/auth_step_layout.dart";
import "package:ruvia_kit/presentation/components/ruvia_button.dart";
import "package:ruvia_kit/presentation/components/ruvia_field.dart";
import "package:ruvia_kit/presentation/components/ruvia_segmented_choice.dart";

/// The first step of sign-in: the email address.
///
/// The app provides [LoginCubit] and [OneTimePasswordCubit] above it. Once a code is on
/// its way, the screen sets up the [OneTimePasswordCubit] and calls [onCodeSent], where
/// the app opens its route of the `OneTimePasswordScreen`.
///
/// With [onSignedInWithPassword], the screen also offers signing in with a username and
/// a password, which only the driver API takes. Once signed in that way, it calls
/// [onSignedInWithPassword].
///
/// [footer] goes below the buttons, such as `RuviaLegalLinks`.
class LoginScreen extends StatefulWidget {
  final Function() onCodeSent;
  final Function()? onSignedInWithPassword;

  /// Says that the last session ended without the user signing out.
  final bool sessionExpired;
  final Widget? footer;

  const LoginScreen({super.key, required this.onCodeSent, this.onSignedInWithPassword, this.sessionExpired = false, this.footer});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _formKey = GlobalKey<FormState>();
  final _emailController = TextEditingController();
  final _usernameController = TextEditingController();
  final _passwordController = TextEditingController();

  @override
  void initState() {
    super.initState();
    _emailController.text = context.read<LoginCubit>().state.email;
  }

  @override
  void dispose() {
    _emailController.dispose();
    _usernameController.dispose();
    _passwordController.dispose();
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

  Future<void> _signInWithPassword() async {
    if (!_formKey.currentState!.validate()) return;
    TextInput.finishAutofillContext();

    final signedIn = await context.read<LoginCubit>().signInWithPassword(username: _usernameController.text, password: _passwordController.text);
    if (!signedIn || !mounted) return;

    widget.onSignedInWithPassword?.call();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = RuviaKitLocalizations.of(context)!;

    return BlocBuilder<LoginCubit, LoginState>(
      builder: (context, loginState) {
        final offersPassword = widget.onSignedInWithPassword != null;
        final usesPassword = offersPassword && loginState.usesPassword;
        final errorType = loginState.errorType;
        final errorMessage = errorType?.getMessage(context, retryAfter: loginState.retryAfter);
        final errorText = errorType?.concernsField == true ? errorMessage : null;

        return Form(
          key: _formKey,
          child: AutofillGroup(
            child: AuthStepLayout(
              title: l10n.signInEmailTitle,
              intro: usesPassword ? l10n.signInPasswordIntro : l10n.signInEmailIntro,
              notice: widget.sessionExpired ? l10n.signInSessionExpired : null,
              alert: errorType?.concernsField == false ? errorMessage : null,
              field: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                spacing: RuviaSpacing.space4,
                children: [
                  if (offersPassword) _buildWayChoice(l10n, loginState),
                  if (usesPassword) ..._buildPasswordFields(l10n, loginState, errorText) else _buildEmailField(l10n, errorText),
                ],
              ),
              actions: [
                if (usesPassword)
                  RuviaButton.primary(
                    key: const Key("loginSignInButton"),
                    label: l10n.signInSubmit,
                    loading: loginState.loadingId == "signingIn",
                    onPressed: _signInWithPassword,
                  )
                else
                  RuviaButton.primary(
                    key: const Key("loginSendCodeButton"),
                    label: l10n.signInSendCode,
                    loading: loginState.loadingId == "requestingCode",
                    onPressed: _requestSignInCode,
                  ),
              ],
              footer: widget.footer,
            ),
          ),
        );
      },
    );
  }

  Widget _buildWayChoice(RuviaKitLocalizations l10n, LoginState loginState) {
    return RuviaSegmentedChoice<bool>(
      label: l10n.signInWayLabel,
      selected: loginState.usesPassword,
      enabled: loginState.loadingId.isEmpty,
      options: [
        RuviaSegmentedChoiceOption(value: false, label: l10n.signInWayEmail, key: const Key("loginWayEmail")),
        RuviaSegmentedChoiceOption(value: true, label: l10n.signInWayUsername, key: const Key("loginWayUsername")),
      ],
      onChanged: (usesPassword) => context.read<LoginCubit>().updateUsesPassword(value: usesPassword),
    );
  }

  Widget _buildEmailField(RuviaKitLocalizations l10n, String? errorText) {
    return RuviaField(
      key: const Key("loginEmailField"),
      label: l10n.signInEmailLabel,
      controller: _emailController,
      errorText: errorText,
      keyboardType: TextInputType.emailAddress,
      textInputAction: TextInputAction.done,
      autofillHints: const [AutofillHints.email],
      autocorrect: false,
      validator: (email) => _looksLikeEmail(email) ? null : l10n.signInInvalidEmail,
      onChanged: (_) => context.read<LoginCubit>().clearError(),
      onSubmitted: (_) => _requestSignInCode(),
    );
  }

  List<Widget> _buildPasswordFields(RuviaKitLocalizations l10n, LoginState loginState, String? errorText) {
    return [
      RuviaField(
        key: const Key("loginUsernameField"),
        label: l10n.signInUsernameLabel,
        controller: _usernameController,
        textInputAction: TextInputAction.next,
        autofillHints: const [AutofillHints.username],
        autocorrect: false,
        validator: (username) => (username ?? "").trim().isEmpty ? l10n.signInMissingUsername : null,
        onChanged: (_) => context.read<LoginCubit>().clearError(),
      ),
      _PasswordField(
        key: const Key("loginPasswordField"),
        controller: _passwordController,
        errorText: errorText,
        onChanged: (_) => context.read<LoginCubit>().clearError(),
        onSubmitted: (_) => _signInWithPassword(),
      ),
    ];
  }

  static bool _looksLikeEmail(String? email) {
    final parts = (email ?? "").trim().split("@");
    return parts.length == 2 && parts.first.isNotEmpty && parts.last.contains(".");
  }
}

/// The password, hidden until the eye button shows it: drivers type it from a note,
/// and seeing it helps them get the hyphens right.
class _PasswordField extends StatefulWidget {
  final TextEditingController controller;
  final String? errorText;
  final Function(String) onChanged;
  final Function(String) onSubmitted;

  const _PasswordField({super.key, required this.controller, required this.errorText, required this.onChanged, required this.onSubmitted});

  @override
  State<_PasswordField> createState() => _PasswordFieldState();
}

class _PasswordFieldState extends State<_PasswordField> {
  bool _shown = false;

  @override
  Widget build(BuildContext context) {
    final l10n = RuviaKitLocalizations.of(context)!;

    return RuviaField(
      label: l10n.signInPasswordLabel,
      controller: widget.controller,
      errorText: widget.errorText,
      keyboardType: TextInputType.visiblePassword,
      textInputAction: TextInputAction.done,
      autofillHints: const [AutofillHints.password],
      autocorrect: false,
      obscureText: !_shown,
      suffixIcon: IconButton(
        key: const Key("loginShowPasswordButton"),
        tooltip: _shown ? l10n.signInHidePassword : l10n.signInShowPassword,
        icon: Icon(_shown ? Icons.visibility_off_outlined : Icons.visibility_outlined),
        onPressed: () => setState(() => _shown = !_shown),
      ),
      validator: (password) => (password ?? "").trim().isEmpty ? l10n.signInMissingPassword : null,
      onChanged: widget.onChanged,
      onSubmitted: widget.onSubmitted,
    );
  }
}
