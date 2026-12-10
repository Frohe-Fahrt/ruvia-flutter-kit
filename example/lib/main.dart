import "package:flutter/material.dart";
import "package:flutter_bloc/flutter_bloc.dart";
import "package:flutter_localizations/flutter_localizations.dart";
import "package:ruvia_kit/ruvia_kit.dart";

/// The API the example signs in to; `--dart-define=RUVIA_API_URL=...` picks another.
const String apiUrl = String.fromEnvironment("RUVIA_API_URL", defaultValue: "http://localhost:4000/api/passenger");

void main() {
  final graphqlService = GraphqlService(endpoint: apiUrl, sessionStore: const SessionStore());
  runApp(ExampleApp(signInRepo: SignInRepo(graphqlService)));
}

class ExampleApp extends StatelessWidget {
  final SignInRepo signInRepo;

  const ExampleApp({super.key, required this.signInRepo});

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (_) => SignInCubit(signInRepo: signInRepo)..init(),
      child: MaterialApp(
        title: "RUVIA Kit",
        theme: RuviaTheme.light,
        darkTheme: RuviaTheme.dark,
        supportedLocales: RuviaKitLocalizations.supportedLocales,
        localizationsDelegates: const [
          RuviaKitLocalizations.delegate,
          GlobalMaterialLocalizations.delegate,
          GlobalWidgetsLocalizations.delegate,
          GlobalCupertinoLocalizations.delegate,
        ],
        home: const _Home(),
      ),
    );
  }
}

/// A splash until the stored session is checked, then sign-in or who is signed in.
class _Home extends StatelessWidget {
  const _Home();

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<SignInCubit, SignInState>(
      buildWhen: (previous, current) => previous.sessionChecked != current.sessionChecked || previous.signedIn != current.signedIn,
      builder: (context, signInState) {
        if (!signInState.sessionChecked) return const Scaffold(body: Center(child: Spinner.page()));
        if (!signInState.signedIn) return const SignInScreen();
        return const _SignedIn();
      },
    );
  }
}

class _SignedIn extends StatelessWidget {
  const _SignedIn();

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final colors = RuviaColors.of(context);

    final compact = MediaQuery.sizeOf(context).width < RuviaSize.compactWindowMaxWidth;

    return Scaffold(
      body: SafeArea(
        child: Align(
          alignment: Alignment.topCenter,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: RuviaSize.contentMaxWidth),
            child: Padding(
              padding: const EdgeInsets.all(RuviaSpacing.space4),
              child: BlocBuilder<SignInCubit, SignInState>(
                builder: (context, signInState) {
                  final user = signInState.user;
                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      const SizedBox(height: RuviaSpacing.space8),
                      const Align(alignment: Alignment.centerLeft, child: RuviaLogo()),
                      const SizedBox(height: RuviaSpacing.space12),
                      // The example's own text is not translated: it is a developer tool.
                      Text("Signed in", style: textTheme.headlineSmall),
                      const SizedBox(height: RuviaSpacing.space2),
                      if (user == null)
                        const Align(alignment: Alignment.centerLeft, child: Spinner.inline())
                      else
                        Text(
                          "${user.name ?? ""}\n${user.email}",
                          key: const Key("signedInUser"),
                          style: textTheme.bodyLarge?.copyWith(color: colors.inkMuted),
                        ),
                      // Like the sign-in screen: at the bottom on a phone, under the text elsewhere.
                      if (compact) const Spacer() else const SizedBox(height: RuviaSpacing.space6),
                      SizedBox(
                        width: double.infinity,
                        child: RuviaButton.secondary(
                          key: const Key("signOutButton"),
                          label: "Sign out",
                          loading: signInState.loadingId == "signingOut",
                          onPressed: () => context.read<SignInCubit>().signOut(),
                        ),
                      ),
                    ],
                  );
                },
              ),
            ),
          ),
        ),
      ),
    );
  }
}
