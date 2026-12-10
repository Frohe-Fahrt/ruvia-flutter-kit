import "dart:async";

import "package:flutter/material.dart";
import "package:flutter_bloc/flutter_bloc.dart";
import "package:flutter_test/flutter_test.dart";
import "package:mocktail/mocktail.dart";
import "package:ruvia_kit/ruvia_kit.dart";

import "../../../helpers/screen_test_harness.dart";

class MockAuthRepo extends Mock implements AuthRepo {}

class MockMainCubit extends Mock implements RuviaMainCubit {}

void main() {
  late MockAuthRepo authRepo;
  late MockMainCubit mainCubit;
  late LoginCubit loginCubit;
  late OneTimePasswordCubit oneTimePasswordCubit;
  late int codesSent;
  final codeExpiresAt = DateTime(2026, 12, 10, 10, 10);

  setUp(() {
    authRepo = MockAuthRepo();
    mainCubit = MockMainCubit();
    when(() => mainCubit.authRepo).thenReturn(authRepo);
    when(() => authRepo.requestSignInCode(any())).thenAnswer((_) async => codeExpiresAt);
    loginCubit = LoginCubit(mainCubit: mainCubit);
    oneTimePasswordCubit = OneTimePasswordCubit(mainCubit: mainCubit);
    codesSent = 0;
  });

  tearDown(() async {
    await loginCubit.close();
    await oneTimePasswordCubit.close();
  });

  Future<void> pumpScreen(WidgetTester tester, {Locale locale = const Locale("de"), ThemeData? theme, bool sessionExpired = false}) {
    return pumpLocalizedScreen(
      tester,
      MultiBlocProvider(
        providers: [
          BlocProvider.value(value: loginCubit),
          BlocProvider.value(value: oneTimePasswordCubit),
        ],
        child: LoginScreen(onCodeSent: () => codesSent++, sessionExpired: sessionExpired),
      ),
      locale: locale,
      theme: theme,
    );
  }

  Future<void> enterEmail(WidgetTester tester, String email) async {
    await tester.enterText(find.byKey(const Key("loginEmailField")), email);
    await tester.tap(find.byKey(const Key("loginSendCodeButton")));
    await tester.pumpAndSettle();
  }

  testWidgets("asks for the email address", (tester) async {
    await pumpScreen(tester);

    expect(find.text("Anmelden"), findsOneWidget);
    expect(find.text("Geben Sie Ihre E-Mail-Adresse ein. Wir schicken Ihnen einen Code zum Anmelden."), findsOneWidget);
    expect(find.text("E-Mail-Adresse"), findsOneWidget);
    expect(find.text("Code senden"), findsOneWidget);
  });

  testWidgets("fills in the email the last code went to", (tester) async {
    await loginCubit.requestSignInCode("a@b.de");

    await pumpScreen(tester);

    expect(find.text("a@b.de"), findsOneWidget);
  });

  testWidgets("asks for a full address before sending a code", (tester) async {
    await pumpScreen(tester);

    await enterEmail(tester, "christian.froh");

    expect(find.text("Bitte die vollständige E-Mail-Adresse eingeben."), findsOneWidget);
    verifyNever(() => authRepo.requestSignInCode(any()));
    expect(codesSent, 0);
  });

  testWidgets("sends the code, sets up the code step and moves on", (tester) async {
    await pumpScreen(tester);

    await enterEmail(tester, " christian.froh+fahrgast@googlemail.com");

    verify(() => authRepo.requestSignInCode(" christian.froh+fahrgast@googlemail.com")).called(1);
    expect(oneTimePasswordCubit.state, OneTimePasswordState(email: "christian.froh+fahrgast@googlemail.com", codeExpiresAt: codeExpiresAt));
    expect(codesSent, 1);
  });

  testWidgets("shows a spinner in the button while the code is on its way", (tester) async {
    final answer = Completer<DateTime>();
    when(() => authRepo.requestSignInCode(any())).thenAnswer((_) => answer.future);
    await pumpScreen(tester);

    await tester.enterText(find.byKey(const Key("loginEmailField")), "a@b.de");
    await tester.tap(find.byKey(const Key("loginSendCodeButton")));
    await tester.pump();

    expect(find.descendant(of: find.byKey(const Key("loginSendCodeButton")), matching: find.byType(Spinner)), findsOneWidget);
    answer.complete(codeExpiresAt);
    await tester.pumpAndSettle();
  });

  testWidgets("says how many minutes to wait after too many codes, and stays", (tester) async {
    when(() => authRepo.requestSignInCode(any())).thenThrow(const TooManyRequestsError("slow", retryAfter: 1740));
    await pumpScreen(tester);

    await enterEmail(tester, "a@b.de");

    expect(find.text("Sie können in 29 Minuten einen neuen Code anfordern."), findsOneWidget);
    expect(codesSent, 0);
  });

  testWidgets("says when there is no connection, and hides it once the email is edited", (tester) async {
    when(() => authRepo.requestSignInCode(any())).thenThrow(const NetworkError("offline"));
    await pumpScreen(tester);

    await enterEmail(tester, "a@b.de");
    expect(find.text("Keine Verbindung. Bitte prüfen Sie Ihr Internet und versuchen Sie es noch einmal."), findsOneWidget);

    await tester.enterText(find.byKey(const Key("loginEmailField")), "a@b.de ");
    await tester.pump();
    expect(find.text("Keine Verbindung. Bitte prüfen Sie Ihr Internet und versuchen Sie es noch einmal."), findsNothing);
  });

  testWidgets("says the session has ended after it ran out", (tester) async {
    await pumpScreen(tester, sessionExpired: true);

    expect(find.text("Ihre Anmeldung ist abgelaufen. Bitte melden Sie sich neu an."), findsOneWidget);
  });

  testWidgets("speaks English in an English app", (tester) async {
    await pumpScreen(tester, locale: const Locale("en"));

    expect(find.text("Sign in"), findsOneWidget);
    expect(find.text("Email address"), findsOneWidget);
    expect(find.text("Send code"), findsOneWidget);
  });

  for (final (mode, theme) in [("light", themeData), ("dark", darkThemeData)]) {
    testWidgets("fits a small phone in the $mode theme with an error and a notice", (tester) async {
      tester.view.physicalSize = const Size(320, 568);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      when(() => authRepo.requestSignInCode(any())).thenThrow(const EmailDeliveryError("rejected"));

      await pumpScreen(tester, theme: theme, sessionExpired: true);
      await enterEmail(tester, "christian.froh+fahrgast@googlemail.com");

      expect(tester.takeException(), isNull);
      expect(find.text("Code senden"), findsOneWidget);
    });
  }
}
