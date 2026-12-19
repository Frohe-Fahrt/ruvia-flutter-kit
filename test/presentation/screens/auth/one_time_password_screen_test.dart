import "dart:async";

import "package:flutter/material.dart";
import "package:flutter/rendering.dart";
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
  late OneTimePasswordCubit cubit;
  late int signIns;
  late int emailChanges;

  setUpAll(() => registerFallbackValue(_session()));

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
    when(
      () => authRepo.signIn(
        email: any(named: "email"),
        code: any(named: "code"),
      ),
    ).thenAnswer((_) async => _session());
    when(() => viewerRepo.me()).thenAnswer((_) async => const User(id: "u-1", email: "a@b.de"));
    cubit = OneTimePasswordCubit(mainCubit: mainCubit)..init(email: "christian.froh+fahrgast@googlemail.com", codeExpiresAt: DateTime(2026, 12, 10, 10, 10));
    signIns = 0;
    emailChanges = 0;
  });

  tearDown(() async {
    await cubit.close();
    await viewerCubit.close();
  });

  Future<void> pumpScreen(WidgetTester tester, {ThemeData? theme}) {
    return pumpLocalizedScreen(
      tester,
      BlocProvider.value(
        value: cubit,
        child: OneTimePasswordScreen(onSignedIn: () => signIns++, onChangeEmail: () => emailChanges++),
      ),
      theme: theme,
    );
  }

  Finder codeField() => find.descendant(of: find.byKey(const Key("oneTimePasswordCodeField")), matching: find.byType(EditableText));

  testWidgets("asks for the code and says where it went and until when it is valid", (tester) async {
    await pumpScreen(tester);

    expect(find.text("Code eingeben"), findsOneWidget);
    expect(find.bySemanticsLabel("Wir haben einen Code an christian.froh+fahrgast@googlemail.com geschickt. Er gilt bis 10:10 Uhr."), findsOneWidget);
  });

  testWidgets("breaks the email in its intro only before the @", (tester) async {
    // The test font draws every character 16 px wide: the 448 px column holds 28 of them.
    // A break at the hyphen would end the second line at "+fahrgast-".
    tester.view.physicalSize = const Size(480, 2000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    cubit.init(email: "christian.froh+fahrgast-neu@googlemail.com", codeExpiresAt: DateTime(2026, 12, 10, 10, 10));
    await pumpScreen(tester);

    final intro = find.byWidgetPredicate(
      (widget) => widget is Text && (widget.semanticsLabel ?? "").startsWith("Wir haben einen Code an christian.froh+fahrgast-neu@"),
    );
    final paragraph = tester.renderObject<RenderParagraph>(find.descendant(of: intro, matching: find.byType(RichText)));
    final text = paragraph.text.toPlainText();
    TextBox boxOf(int offset) => paragraph.getBoxesForSelection(TextSelection(baseOffset: offset, extentOffset: offset + 1)).single;
    expect(boxOf(text.indexOf("-") + 1).top, boxOf(text.indexOf("-")).top);
    expect(boxOf(text.indexOf("@")).left, lessThan(1));
  });

  testWidgets("signs in on its own once six digits are typed, then moves on", (tester) async {
    await pumpScreen(tester);

    await tester.enterText(codeField(), "123456");
    await _pumpPastSignIn(tester);

    verify(() => authRepo.signIn(email: "christian.froh+fahrgast@googlemail.com", code: "123456")).called(1);
    expect(signIns, 1);
  });

  testWidgets("keeps showing the step while the app moves on after the sign-in", (tester) async {
    await pumpScreen(tester);

    await tester.enterText(codeField(), "123456");
    await _pumpPastSignIn(tester);

    expect(cubit.state.codeExpiresAt, isNull);
    expect(find.bySemanticsLabel("Wir haben einen Code an christian.froh+fahrgast@googlemail.com geschickt. Er gilt bis 10:10 Uhr."), findsOneWidget);
    expect(find.text("123456"), findsOneWidget);
  });

  testWidgets("shows a spinner in the button while the code is checked", (tester) async {
    final answer = Completer<Session>();
    when(
      () => authRepo.signIn(
        email: any(named: "email"),
        code: any(named: "code"),
      ),
    ).thenAnswer((_) => answer.future);
    await pumpScreen(tester);

    await tester.enterText(codeField(), "123456");
    await tester.pump();

    expect(find.descendant(of: find.byKey(const Key("oneTimePasswordSubmitButton")), matching: find.byType(Spinner)), findsOneWidget);
    answer.complete(_session());
    await _pumpPastSignIn(tester);
  });

  testWidgets("keeps digits only, six at most", (tester) async {
    await pumpScreen(tester);

    await tester.enterText(codeField(), "12a3 45678");
    await _pumpPastSignIn(tester);

    verify(
      () => authRepo.signIn(
        email: any(named: "email"),
        code: "123456",
      ),
    ).called(1);
  });

  testWidgets("asks for all six digits before signing in", (tester) async {
    await pumpScreen(tester);

    await tester.enterText(codeField(), "123");
    await tester.tap(find.byKey(const Key("oneTimePasswordSubmitButton")));
    await tester.pumpAndSettle();

    expect(find.text("Bitte alle sechs Ziffern eingeben."), findsOneWidget);
    verifyNever(
      () => authRepo.signIn(
        email: any(named: "email"),
        code: any(named: "code"),
      ),
    );
  });

  testWidgets("says when the code does not match, stays, and hides it once the code is edited", (tester) async {
    when(
      () => authRepo.signIn(
        email: any(named: "email"),
        code: any(named: "code"),
      ),
    ).thenThrow(const InvalidSignInCodeError("wrong"));
    await pumpScreen(tester);

    await tester.enterText(codeField(), "000000");
    await tester.pumpAndSettle();
    expect(find.text("Dieser Code passt nicht. Bitte den Code aus der neuesten E-Mail eingeben."), findsOneWidget);
    expect(find.byKey(const Key("authStepAlert")), findsNothing);
    expect(signIns, 0);

    await tester.enterText(codeField(), "00000");
    await tester.pump();
    expect(find.text("Dieser Code passt nicht. Bitte den Code aus der neuesten E-Mail eingeben."), findsNothing);
  });

  testWidgets("sends a new code, says so and empties the field", (tester) async {
    when(() => authRepo.requestSignInCode(any())).thenAnswer((_) async => DateTime(2026, 12, 10, 10, 20));
    await pumpScreen(tester);
    await tester.enterText(codeField(), "12");

    await tester.tap(find.byKey(const Key("oneTimePasswordResendCodeButton")));
    await tester.pumpAndSettle();

    verify(() => authRepo.requestSignInCode("christian.froh+fahrgast@googlemail.com")).called(1);
    expect(find.text("Wir haben Ihnen einen neuen Code geschickt."), findsOneWidget);
    expect(find.textContaining("Er gilt bis 10:20 Uhr."), findsOneWidget);
    expect(tester.widget<EditableText>(codeField()).controller.text, "");
  });

  testWidgets("says above the buttons how long to wait when a new code is asked for too often", (tester) async {
    when(() => authRepo.requestSignInCode(any())).thenThrow(const TooManyRequestsError("slow", retryAfter: 300));
    await pumpScreen(tester);

    await tester.tap(find.byKey(const Key("oneTimePasswordResendCodeButton")));
    await tester.pumpAndSettle();

    expect(
      find.descendant(of: find.byKey(const Key("authStepAlert")), matching: find.text("Sie können in 5 Minuten einen neuen Code anfordern.")),
      findsOneWidget,
    );
    expect(tester.getRect(find.byKey(const Key("authStepAlert"))).bottom, lessThan(tester.getRect(find.byKey(const Key("oneTimePasswordSubmitButton"))).top));
    expect(find.text("Sie können in 5 Minuten einen neuen Code anfordern."), findsOneWidget);
  });

  testWidgets("drops the call for six digits once a new code is on its way", (tester) async {
    when(() => authRepo.requestSignInCode(any())).thenAnswer((_) async => DateTime(2026, 12, 10, 10, 20));
    await pumpScreen(tester);
    await tester.enterText(codeField(), "123");
    await tester.tap(find.byKey(const Key("oneTimePasswordSubmitButton")));
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const Key("oneTimePasswordResendCodeButton")));
    await tester.pumpAndSettle();

    expect(find.text("Bitte alle sechs Ziffern eingeben."), findsNothing);
    expect(find.text("Wir haben Ihnen einen neuen Code geschickt."), findsOneWidget);
  });

  testWidgets("goes back to the email by button", (tester) async {
    await pumpScreen(tester);

    await tester.tap(find.byKey(const Key("oneTimePasswordChangeEmailButton")));
    await tester.pumpAndSettle();

    expect(emailChanges, 1);
  });

  testWidgets("shows nothing without a code sent", (tester) async {
    await cubit.close();
    cubit = OneTimePasswordCubit(mainCubit: mainCubit);

    await pumpScreen(tester);

    expect(find.byKey(const Key("oneTimePasswordCodeField")), findsNothing);
  });

  for (final (mode, theme) in [("light", themeData), ("dark", darkThemeData)]) {
    testWidgets("fits a small phone in the $mode theme", (tester) async {
      tester.view.physicalSize = const Size(320, 568);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);

      await pumpScreen(tester, theme: theme);

      expect(tester.takeException(), isNull);
      expect(find.text("Andere E-Mail-Adresse"), findsOneWidget);
    });
  }

  testWidgets("keeps the error under the field in view, clear of the buttons, above the keyboard", (tester) async {
    tester.view.physicalSize = const Size(402, 874);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await pumpScreen(tester);
    tester.view.viewInsets = const FakeViewPadding(bottom: 336);
    await tester.pumpAndSettle();

    await tester.enterText(codeField(), "111");
    await tester.tap(find.byKey(const Key("oneTimePasswordSubmitButton")));
    await tester.pumpAndSettle();

    final error = tester.getRect(find.text("Bitte alle sechs Ziffern eingeben."));
    expect(error.bottom, lessThanOrEqualTo(874 - 336));
    expect(error.overlaps(tester.getRect(find.byKey(const Key("oneTimePasswordSubmitButton")))), isFalse);
  });

  group("accessibility", () {
    testWidgets("passes the accessibility checks in light and dark, and with text at 200 %", (tester) async {
      await expectAccessibleInEveryMode(tester, (theme) => pumpScreen(tester, theme: theme));
    });
  });
}

/// The button keeps its spinner while the app moves on, so the screen never settles after a sign-in.
Future<void> _pumpPastSignIn(WidgetTester tester) async {
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 100));
}

Session _session() =>
    Session(accessToken: "access-1", accessTokenExpiresAt: DateTime(2026, 12, 10, 10, 15), refreshToken: "refresh-1", expiresAt: DateTime(2027, 2, 8, 10));
