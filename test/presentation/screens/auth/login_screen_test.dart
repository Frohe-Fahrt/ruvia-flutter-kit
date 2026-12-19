import "dart:async";

import "package:flutter/material.dart";
import "package:flutter_bloc/flutter_bloc.dart";
import "package:flutter_test/flutter_test.dart";
import "package:mocktail/mocktail.dart";
import "package:ruvia_kit/ruvia_kit.dart";
import "package:ruvia_kit/testing.dart";

import "../../../helpers/screen_test_harness.dart";

class MockAuthRepo extends Mock implements AuthRepo {}

class MockViewerRepo extends Mock implements ViewerRepo {}

class MockGraphqlService extends Mock implements GraphqlService {}

class MockMainCubit extends Mock implements RuviaMainCubit {}

void main() {
  late MockAuthRepo authRepo;
  late MockViewerRepo viewerRepo;
  late MockGraphqlService graphqlService;
  late ViewerCubit viewerCubit;
  late MockMainCubit mainCubit;
  late LoginCubit loginCubit;
  late OneTimePasswordCubit oneTimePasswordCubit;
  late int codesSent;
  late int passwordSignIns;
  final codeExpiresAt = DateTime(2026, 12, 10, 10, 10);
  final session = Session(
    accessToken: "access-1",
    accessTokenExpiresAt: DateTime(2026, 12, 13, 10, 15),
    refreshToken: "refresh-1",
    expiresAt: DateTime(2027, 2, 11, 10),
  );

  setUpAll(() => registerFallbackValue(session));

  setUp(() {
    authRepo = MockAuthRepo();
    viewerRepo = MockViewerRepo();
    graphqlService = MockGraphqlService();
    viewerCubit = ViewerCubit();
    mainCubit = MockMainCubit();
    when(() => mainCubit.authRepo).thenReturn(authRepo);
    when(() => mainCubit.viewerRepo).thenReturn(viewerRepo);
    when(() => mainCubit.viewerCubit).thenReturn(viewerCubit);
    when(() => mainCubit.updateAuthenticated(value: any(named: "value"))).thenAnswer((_) async {});
    when(() => authRepo.graphqlService).thenReturn(graphqlService);
    when(() => graphqlService.startSession(any())).thenAnswer((_) async {});
    when(() => authRepo.requestSignInCode(any())).thenAnswer((_) async => codeExpiresAt);
    when(() => viewerRepo.me()).thenAnswer((_) async => const User(id: "u-2", name: "Erika Krüger", username: "erikakrueger", roles: [Role.driver]));
    loginCubit = LoginCubit(mainCubit: mainCubit);
    oneTimePasswordCubit = OneTimePasswordCubit(mainCubit: mainCubit);
    codesSent = 0;
    passwordSignIns = 0;
  });

  tearDown(() async {
    await loginCubit.close();
    await oneTimePasswordCubit.close();
    await viewerCubit.close();
  });

  Future<void> pumpScreen(
    WidgetTester tester, {
    Locale locale = const Locale("de"),
    ThemeData? theme,
    bool sessionExpired = false,
    bool offersPassword = false,
    Widget? footer,
  }) {
    return pumpLocalizedScreen(
      tester,
      MultiBlocProvider(
        providers: [
          BlocProvider.value(value: loginCubit),
          BlocProvider.value(value: oneTimePasswordCubit),
        ],
        child: LoginScreen(
          onCodeSent: () => codesSent++,
          onSignedInWithPassword: offersPassword ? () => passwordSignIns++ : null,
          sessionExpired: sessionExpired,
          footer: footer,
        ),
      ),
      locale: locale,
      theme: theme,
    );
  }

  Future<void> chooseUsername(WidgetTester tester) async {
    await tester.ensureVisible(find.byKey(const Key("loginWayUsername")));
    await tester.tap(find.byKey(const Key("loginWayUsername")));
    await tester.pumpAndSettle();
  }

  Future<void> enterPassword(WidgetTester tester, {required String username, required String password}) async {
    await tester.enterText(find.byKey(const Key("loginUsernameField")), username);
    await tester.enterText(find.byKey(const Key("loginPasswordField")), password);
    await tester.ensureVisible(find.byKey(const Key("loginSignInButton")));
    await tester.tap(find.byKey(const Key("loginSignInButton")));
    await tester.pumpAndSettle();
  }

  Future<void> enterEmail(WidgetTester tester, String email) async {
    await tester.enterText(find.byKey(const Key("loginEmailField")), email);
    await tester.ensureVisible(find.byKey(const Key("loginSendCodeButton")));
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
    await tester.ensureVisible(find.byKey(const Key("loginSendCodeButton")));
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

    // Once, in the alert, and not under the field as well.
    expect(find.text("Sie können in 29 Minuten einen neuen Code anfordern."), findsOneWidget);
    expect(
      find.descendant(of: find.byKey(const Key("authStepAlert")), matching: find.text("Sie können in 29 Minuten einen neuen Code anfordern.")),
      findsOneWidget,
    );
    expect(codesSent, 0);
  });

  testWidgets("says right above the button what failed with the request, on a phone too", (tester) async {
    tester.view.physicalSize = const Size(402, 874);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    when(() => authRepo.requestSignInCode(any())).thenThrow(const TooManyRequestsError("slow", retryAfter: 1740));
    await pumpScreen(tester);

    await enterEmail(tester, "a@b.de");

    expect(tester.getRect(find.byKey(const Key("authStepAlert"))).bottom, tester.getRect(find.byKey(const Key("loginSendCodeButton"))).top - 16);
  });

  testWidgets("says when there is no connection, and hides it once the email is edited", (tester) async {
    when(() => authRepo.requestSignInCode(any())).thenThrow(const NetworkError("offline"));
    await pumpScreen(tester);

    await enterEmail(tester, "a@b.de");
    expect(
      find.descendant(
        of: find.byKey(const Key("authStepAlert")),
        matching: find.text("Keine Verbindung. Bitte prüfen Sie Ihr Internet und versuchen Sie es noch einmal."),
      ),
      findsOneWidget,
    );

    await tester.enterText(find.byKey(const Key("loginEmailField")), "a@b.de ");
    await tester.pump();
    expect(find.text("Keine Verbindung. Bitte prüfen Sie Ihr Internet und versuchen Sie es noch einmal."), findsNothing);
  });

  testWidgets("shows the footer below the button", (tester) async {
    await pumpScreen(tester, footer: const Text("Impressum", key: Key("loginFooter")));

    expect(tester.getTopLeft(find.byKey(const Key("loginFooter"))).dy, greaterThan(tester.getBottomLeft(find.byKey(const Key("loginSendCodeButton"))).dy));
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

  group("with a username", () {
    testWidgets("offers no choice to an app without the password", (tester) async {
      await pumpScreen(tester);

      expect(find.byKey(const Key("loginWayUsername")), findsNothing);
      expect(find.text("Mit Benutzername"), findsNothing);
    });

    testWidgets("starts with the email and offers the username beside it", (tester) async {
      await pumpScreen(tester, offersPassword: true);

      expect(find.text("Mit E-Mail"), findsOneWidget);
      expect(find.text("Mit Benutzername"), findsOneWidget);
      expect(find.byKey(const Key("loginEmailField")), findsOneWidget);
      expect(find.byKey(const Key("loginUsernameField")), findsNothing);
    });

    testWidgets("asks for the username and the password from the control centre", (tester) async {
      await pumpScreen(tester, offersPassword: true);

      await chooseUsername(tester);

      expect(find.text("Benutzername und Passwort bekommen Sie von Ihrer Leitstelle."), findsOneWidget);
      expect(find.text("Benutzername"), findsOneWidget);
      expect(find.text("Passwort"), findsOneWidget);
      expect(find.text("Anmelden"), findsNWidgets(2));
      expect(find.byKey(const Key("loginEmailField")), findsNothing);
      expect(find.byKey(const Key("loginSendCodeButton")), findsNothing);
    });

    testWidgets("signs in, marks the app signed in and moves on", (tester) async {
      when(() => authRepo.signInWithPassword(username: " ErikaKrueger", password: "sonnig-ahorn-27 ")).thenAnswer((_) async => session);
      await pumpScreen(tester, offersPassword: true);
      await chooseUsername(tester);

      await enterPassword(tester, username: " ErikaKrueger", password: "sonnig-ahorn-27 ");

      verify(() => graphqlService.startSession(session)).called(1);
      verify(() => mainCubit.updateAuthenticated(value: true)).called(1);
      expect(passwordSignIns, 1);
      expect(codesSent, 0);
    });

    testWidgets("asks for both before signing in", (tester) async {
      await pumpScreen(tester, offersPassword: true);
      await chooseUsername(tester);

      await enterPassword(tester, username: " ", password: "");

      expect(find.text("Bitte geben Sie Ihren Benutzernamen ein."), findsOneWidget);
      expect(find.text("Bitte geben Sie Ihr Passwort ein."), findsOneWidget);
      verifyNever(
        () => authRepo.signInWithPassword(
          username: any(named: "username"),
          password: any(named: "password"),
        ),
      );
    });

    testWidgets("hides the password until the eye shows it", (tester) async {
      await pumpScreen(tester, offersPassword: true);
      await chooseUsername(tester);
      await tester.enterText(find.byKey(const Key("loginPasswordField")), "sonnig-ahorn-27");
      await tester.pump();

      TextField passwordField() => tester.widget<TextField>(find.descendant(of: find.byKey(const Key("loginPasswordField")), matching: find.byType(TextField)));
      expect(passwordField().obscureText, isTrue);
      expect(find.byTooltip("Passwort zeigen"), findsOneWidget);

      await tester.ensureVisible(find.byKey(const Key("loginShowPasswordButton")));
      await tester.tap(find.byKey(const Key("loginShowPasswordButton")));
      await tester.pump();

      expect(passwordField().obscureText, isFalse);
      expect(find.byTooltip("Passwort verbergen"), findsOneWidget);
    });

    testWidgets("says when the username or the password is wrong, and stays", (tester) async {
      when(
        () => authRepo.signInWithPassword(
          username: any(named: "username"),
          password: any(named: "password"),
        ),
      ).thenThrow(const InvalidCredentialsError("wrong"));
      await pumpScreen(tester, offersPassword: true);
      await chooseUsername(tester);

      await enterPassword(tester, username: "erikakrueger", password: "sonnig ahorn 27");

      expect(find.text("Benutzername oder Passwort stimmt nicht. Achten Sie auf die Bindestriche, etwa sonnig-ahorn-27."), findsOneWidget);
      expect(find.byKey(const Key("authStepAlert")), findsNothing);
      expect(passwordSignIns, 0);
    });

    testWidgets("says how long a locked username waits", (tester) async {
      when(
        () => authRepo.signInWithPassword(
          username: any(named: "username"),
          password: any(named: "password"),
        ),
      ).thenThrow(const TooManyRequestsError("locked", retryAfter: 7200));
      await pumpScreen(tester, offersPassword: true);
      await chooseUsername(tester);

      await enterPassword(tester, username: "erikakrueger", password: "sonnig-ahorn-27");

      expect(
        find.descendant(
          of: find.byKey(const Key("authStepAlert")),
          matching: find.text("Zu viele Versuche. Bitte warten Sie 2 Stunden, oder fragen Sie die Leitstelle nach einem neuen Passwort."),
        ),
        findsOneWidget,
      );
    });

    testWidgets("shows a spinner in the button while the password is checked", (tester) async {
      final answer = Completer<Session>();
      when(
        () => authRepo.signInWithPassword(
          username: any(named: "username"),
          password: any(named: "password"),
        ),
      ).thenAnswer((_) => answer.future);
      await pumpScreen(tester, offersPassword: true);
      await chooseUsername(tester);

      await tester.enterText(find.byKey(const Key("loginUsernameField")), "erikakrueger");
      await tester.enterText(find.byKey(const Key("loginPasswordField")), "sonnig-ahorn-27");
      await tester.ensureVisible(find.byKey(const Key("loginSignInButton")));
      await tester.tap(find.byKey(const Key("loginSignInButton")));
      await tester.pump();

      expect(find.descendant(of: find.byKey(const Key("loginSignInButton")), matching: find.byType(Spinner)), findsOneWidget);
      answer.complete(session);
      await tester.pumpAndSettle();
    });

    testWidgets("goes back to the email and keeps it", (tester) async {
      await pumpScreen(tester, offersPassword: true);
      await tester.enterText(find.byKey(const Key("loginEmailField")), "a@b.de");
      await chooseUsername(tester);

      await tester.tap(find.byKey(const Key("loginWayEmail")));
      await tester.pumpAndSettle();

      expect(find.text("a@b.de"), findsOneWidget);
      expect(find.byKey(const Key("loginSendCodeButton")), findsOneWidget);
    });

    testWidgets("speaks English in an English app", (tester) async {
      await pumpScreen(tester, offersPassword: true, locale: const Locale("en"));
      await chooseUsername(tester);

      expect(find.text("With email"), findsOneWidget);
      expect(find.text("With username"), findsOneWidget);
      expect(find.text("Username"), findsOneWidget);
      expect(find.text("Password"), findsOneWidget);
    });

    for (final (mode, theme) in [("light", themeData), ("dark", darkThemeData)]) {
      testWidgets("fits a small phone in the $mode theme with the longest error and a notice", (tester) async {
        tester.view.physicalSize = const Size(320, 568);
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.reset);
        when(
          () => authRepo.signInWithPassword(
            username: any(named: "username"),
            password: any(named: "password"),
          ),
        ).thenThrow(const TooManyRequestsError("locked", retryAfter: 900));

        await pumpScreen(tester, theme: theme, sessionExpired: true, offersPassword: true);
        await chooseUsername(tester);
        await enterPassword(tester, username: "erikakrueger", password: "sonnig-ahorn-27");

        expect(tester.takeException(), isNull);
        expect(find.byKey(const Key("loginSignInButton")), findsOneWidget);
      });
    }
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

  group("accessibility", () {
    testWidgets("passes the accessibility checks in light and dark, and with text at 200 %", (tester) async {
      await expectAccessibleInEveryMode(tester, (theme) => pumpScreen(tester, theme: theme, sessionExpired: true, offersPassword: true));
    });
  });
}
