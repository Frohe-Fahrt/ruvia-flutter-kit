import "dart:async";

import "package:flutter/material.dart";
import "package:flutter_bloc/flutter_bloc.dart";
import "package:flutter_test/flutter_test.dart";
import "package:mocktail/mocktail.dart";
import "package:ruvia_kit/ruvia_kit.dart";

import "../../../helpers/screen_test_harness.dart";

class MockSignInRepo extends Mock implements SignInRepo {}

class MockGraphqlService extends Mock implements GraphqlService {}

void main() {
  late MockSignInRepo signInRepo;
  late MockGraphqlService graphqlService;
  late StreamController<Session?> sessionChanges;
  late SignInCubit cubit;
  final codeExpiresAt = DateTime(2026, 12, 10, 10, 10);

  setUpAll(() => registerFallbackValue(_session()));

  setUp(() {
    signInRepo = MockSignInRepo();
    graphqlService = MockGraphqlService();
    sessionChanges = StreamController<Session?>.broadcast();
    when(() => signInRepo.graphqlService).thenReturn(graphqlService);
    when(() => graphqlService.sessionChanges).thenAnswer((_) => sessionChanges.stream);
    when(() => graphqlService.startSession(any())).thenAnswer((_) async {});
    when(() => signInRepo.requestSignInCode(email: any(named: "email"))).thenAnswer((_) async => codeExpiresAt);
    when(() => signInRepo.me()).thenAnswer((_) async => const User(id: "u-1", email: "a@b.de"));
    cubit = SignInCubit(signInRepo: signInRepo);
  });

  tearDown(() async {
    await cubit.close();
    await sessionChanges.close();
  });

  Future<void> pumpScreen(WidgetTester tester, {Locale locale = const Locale("de"), ThemeData? theme}) {
    return pumpLocalizedScreen(
      tester,
      BlocProvider.value(value: cubit, child: const SignInScreen()),
      locale: locale,
      theme: theme,
    );
  }

  Future<void> enterEmail(WidgetTester tester, String email) async {
    await tester.enterText(find.byKey(const Key("signInEmailField")), email);
    await tester.tap(find.byKey(const Key("signInSendCodeButton")));
    await tester.pumpAndSettle();
  }

  Finder codeField() => find.descendant(of: find.byKey(const Key("signInCodeField")), matching: find.byType(EditableText));

  group("email step", () {
    testWidgets("asks for the email address", (tester) async {
      await pumpScreen(tester);

      expect(find.text("Anmelden"), findsOneWidget);
      expect(find.text("Geben Sie Ihre E-Mail-Adresse ein. Wir schicken Ihnen einen Code zum Anmelden."), findsOneWidget);
      expect(find.text("E-Mail-Adresse"), findsOneWidget);
      expect(find.text("Code senden"), findsOneWidget);
      expect(find.byType(RuviaLogo), findsOneWidget);
    });

    testWidgets("asks for a full address before sending a code", (tester) async {
      await pumpScreen(tester);

      await enterEmail(tester, "christian.froh");

      expect(find.text("Bitte die vollständige E-Mail-Adresse eingeben."), findsOneWidget);
      verifyNever(() => signInRepo.requestSignInCode(email: any(named: "email")));
    });

    testWidgets("sends the code and moves on to entering it", (tester) async {
      await pumpScreen(tester);

      await enterEmail(tester, "christian.froh+fahrgast@googlemail.com");

      verify(() => signInRepo.requestSignInCode(email: "christian.froh+fahrgast@googlemail.com")).called(1);
      expect(find.text("Code eingeben"), findsOneWidget);
      expect(find.text("Wir haben einen Code an christian.froh+fahrgast@googlemail.com geschickt. Er gilt bis 10:10 Uhr."), findsOneWidget);
    });

    testWidgets("shows a spinner in the button while the code is on its way", (tester) async {
      final answer = Completer<DateTime>();
      when(() => signInRepo.requestSignInCode(email: any(named: "email"))).thenAnswer((_) => answer.future);
      await pumpScreen(tester);

      await tester.enterText(find.byKey(const Key("signInEmailField")), "a@b.de");
      await tester.tap(find.byKey(const Key("signInSendCodeButton")));
      await tester.pump();

      expect(find.descendant(of: find.byKey(const Key("signInSendCodeButton")), matching: find.byType(Spinner)), findsOneWidget);
      answer.complete(codeExpiresAt);
      await tester.pumpAndSettle();
    });

    testWidgets("says how many minutes to wait after too many codes", (tester) async {
      when(() => signInRepo.requestSignInCode(email: any(named: "email"))).thenThrow(const TooManyRequestsError("slow", retryAfter: 1740));
      await pumpScreen(tester);

      await enterEmail(tester, "a@b.de");

      expect(find.text("Sie können in 29 Minuten einen neuen Code anfordern."), findsOneWidget);
    });

    testWidgets("says when there is no connection, and hides it once the email is edited", (tester) async {
      when(() => signInRepo.requestSignInCode(email: any(named: "email"))).thenThrow(const NetworkError("offline"));
      await pumpScreen(tester);

      await enterEmail(tester, "a@b.de");
      expect(find.text("Keine Verbindung. Bitte prüfen Sie Ihr Internet und versuchen Sie es noch einmal."), findsOneWidget);

      await tester.enterText(find.byKey(const Key("signInEmailField")), "a@b.de ");
      await tester.pump();
      expect(find.text("Keine Verbindung. Bitte prüfen Sie Ihr Internet und versuchen Sie es noch einmal."), findsNothing);
    });

    testWidgets("says the session has ended after it ran out", (tester) async {
      when(() => graphqlService.restoreSession()).thenAnswer((_) async => _session());
      await cubit.init();
      await pumpScreen(tester);

      // The stream was opened in setUp, outside the test's fake clock: let it deliver.
      sessionChanges.add(null);
      await tester.runAsync(pumpEventQueue);
      await tester.pumpAndSettle();

      expect(find.text("Ihre Anmeldung ist abgelaufen. Bitte melden Sie sich neu an."), findsOneWidget);
    });

    testWidgets("speaks English in an English app", (tester) async {
      await pumpScreen(tester, locale: const Locale("en"));

      expect(find.text("Sign in"), findsOneWidget);
      expect(find.text("Email address"), findsOneWidget);
      expect(find.text("Send code"), findsOneWidget);
    });
  });

  group("code step", () {
    testWidgets("signs in on its own once six digits are typed", (tester) async {
      when(() => signInRepo.signIn(email: "a@b.de", code: "123456")).thenAnswer((_) async => _session());
      await pumpScreen(tester);
      await enterEmail(tester, "a@b.de");

      await tester.enterText(codeField(), "123456");
      await tester.pumpAndSettle();

      verify(() => signInRepo.signIn(email: "a@b.de", code: "123456")).called(1);
      expect(cubit.state.signedIn, isTrue);
    });

    testWidgets("keeps digits only, six at most", (tester) async {
      when(
        () => signInRepo.signIn(
          email: any(named: "email"),
          code: any(named: "code"),
        ),
      ).thenAnswer((_) async => _session());
      await pumpScreen(tester);
      await enterEmail(tester, "a@b.de");

      await tester.enterText(codeField(), "12a3 45678");
      await tester.pumpAndSettle();

      verify(() => signInRepo.signIn(email: "a@b.de", code: "123456")).called(1);
    });

    testWidgets("asks for all six digits before signing in", (tester) async {
      await pumpScreen(tester);
      await enterEmail(tester, "a@b.de");

      await tester.enterText(codeField(), "123");
      await tester.tap(find.byKey(const Key("signInSubmitButton")));
      await tester.pumpAndSettle();

      expect(find.text("Bitte alle sechs Ziffern eingeben."), findsOneWidget);
      verifyNever(
        () => signInRepo.signIn(
          email: any(named: "email"),
          code: any(named: "code"),
        ),
      );
    });

    testWidgets("says when the code does not match, and hides it once the code is edited", (tester) async {
      when(
        () => signInRepo.signIn(
          email: any(named: "email"),
          code: any(named: "code"),
        ),
      ).thenThrow(const InvalidSignInCodeError("wrong"));
      await pumpScreen(tester);
      await enterEmail(tester, "a@b.de");

      await tester.enterText(codeField(), "000000");
      await tester.pumpAndSettle();
      expect(find.text("Dieser Code passt nicht. Bitte den Code aus der neuesten E-Mail eingeben."), findsOneWidget);

      await tester.enterText(codeField(), "00000");
      await tester.pump();
      expect(find.text("Dieser Code passt nicht. Bitte den Code aus der neuesten E-Mail eingeben."), findsNothing);
    });

    testWidgets("sends a new code, says so and empties the field", (tester) async {
      await pumpScreen(tester);
      await enterEmail(tester, "a@b.de");
      await tester.enterText(codeField(), "12");
      when(() => signInRepo.requestSignInCode(email: any(named: "email"))).thenAnswer((_) async => DateTime(2026, 12, 10, 10, 20));

      await tester.tap(find.byKey(const Key("signInResendCodeButton")));
      await tester.pumpAndSettle();

      expect(find.text("Wir haben Ihnen einen neuen Code geschickt."), findsOneWidget);
      expect(find.textContaining("Er gilt bis 10:20 Uhr."), findsOneWidget);
      expect(tester.widget<EditableText>(codeField()).controller.text, "");
    });

    testWidgets("drops the call for six digits once a new code is on its way", (tester) async {
      await pumpScreen(tester);
      await enterEmail(tester, "a@b.de");
      await tester.enterText(codeField(), "123");
      await tester.tap(find.byKey(const Key("signInSubmitButton")));
      await tester.pumpAndSettle();
      when(() => signInRepo.requestSignInCode(email: any(named: "email"))).thenAnswer((_) async => DateTime(2026, 12, 10, 10, 20));

      await tester.tap(find.byKey(const Key("signInResendCodeButton")));
      await tester.pumpAndSettle();

      expect(find.text("Bitte alle sechs Ziffern eingeben."), findsNothing);
      expect(find.text("Wir haben Ihnen einen neuen Code geschickt."), findsOneWidget);
    });

    testWidgets("goes back to the email, keeping it, by button", (tester) async {
      await pumpScreen(tester);
      await enterEmail(tester, "a@b.de");

      await tester.tap(find.byKey(const Key("signInChangeEmailButton")));
      await tester.pumpAndSettle();

      expect(find.text("Code senden"), findsOneWidget);
      expect(find.text("a@b.de"), findsOneWidget);
    });

    testWidgets("goes back to the email on the system back gesture", (tester) async {
      await pumpScreen(tester);
      await enterEmail(tester, "a@b.de");

      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();

      expect(find.text("Code senden"), findsOneWidget);
    });
  });

  group("layout", () {
    for (final (mode, theme) in [("light", RuviaTheme.light), ("dark", RuviaTheme.dark)]) {
      testWidgets("fits a small phone in the $mode theme on both steps", (tester) async {
        tester.view.physicalSize = const Size(320, 568);
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.reset);

        await pumpScreen(tester, theme: theme);
        await enterEmail(tester, "christian.froh+fahrgast@googlemail.com");

        expect(tester.takeException(), isNull);
        expect(find.text("Andere E-Mail-Adresse"), findsOneWidget);
      });
    }

    testWidgets("keeps the error under the code field in view, clear of the buttons, above the keyboard", (tester) async {
      tester.view.physicalSize = const Size(402, 874);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await pumpScreen(tester);
      await enterEmail(tester, "christian.froh+fahrgast@googlemail.com");
      tester.view.viewInsets = const FakeViewPadding(bottom: 336);
      await tester.pumpAndSettle();

      await tester.enterText(codeField(), "111");
      await tester.tap(find.byKey(const Key("signInSubmitButton")));
      await tester.pumpAndSettle();

      final error = tester.getRect(find.text("Bitte alle sechs Ziffern eingeben."));
      expect(error.bottom, lessThanOrEqualTo(874 - 336));
      expect(error.overlaps(tester.getRect(find.byKey(const Key("signInSubmitButton")))), isFalse);
    });

    testWidgets("pins the button to the bottom on a phone", (tester) async {
      tester.view.physicalSize = const Size(402, 874);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);

      await pumpScreen(tester);

      // 874 high, less the 8 + 8 gaps below the last button.
      expect(tester.getBottomLeft(find.byKey(const Key("signInSendCodeButton"))).dy, 874 - 16);
    });

    testWidgets("puts the button right under the field in a browser window", (tester) async {
      tester.view.physicalSize = const Size(1280, 800);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);

      await pumpScreen(tester);

      final field = tester.getRect(find.byType(TextField));
      expect(tester.getTopLeft(find.byKey(const Key("signInSendCodeButton"))).dy, field.bottom + 24);
    });

    testWidgets("is at most 480 wide on a tablet", (tester) async {
      tester.view.physicalSize = const Size(1024, 768);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);

      await pumpScreen(tester);

      expect(tester.getSize(find.byKey(const Key("signInSendCodeButton"))).width, 480 - 2 * 16);
    });
  });
}

Session _session() =>
    Session(accessToken: "access-1", accessTokenExpiresAt: DateTime(2026, 12, 10, 10, 15), refreshToken: "refresh-1", expiresAt: DateTime(2027, 2, 8, 10));
