import "dart:async";

import "package:flutter/material.dart";
import "package:flutter_test/flutter_test.dart";
import "package:mocktail/mocktail.dart";
import "package:ruvia_kit/ruvia_kit.dart";
import "package:ruvia_kit/testing.dart";
import "package:ruvia_kit_example/config/app_routes.dart";
import "package:ruvia_kit_example/config/go_router.dart";
import "package:ruvia_kit_example/main_common.dart";
import "package:ruvia_kit_example/presentation/screens/home_screen.dart";
import "package:shared_preferences/shared_preferences.dart";

class MockAuthRepo extends Mock implements AuthRepo {}

class MockViewerRepo extends Mock implements ViewerRepo {}

class MockGraphqlService extends Mock implements GraphqlService {}

void main() {
  late MockAuthRepo authRepo;
  late MockViewerRepo viewerRepo;
  late MockGraphqlService graphqlService;
  late StreamController<Session?> sessionChanges;

  setUpAll(() => registerFallbackValue(_session()));

  setUp(() {
    addTearDown(useMapPlaceholder());
    authRepo = MockAuthRepo();
    viewerRepo = MockViewerRepo();
    graphqlService = MockGraphqlService();
    sessionChanges = StreamController<Session?>.broadcast();
    when(() => authRepo.graphqlService).thenReturn(graphqlService);
    when(() => graphqlService.sessionChanges).thenAnswer((_) => sessionChanges.stream);
    when(() => graphqlService.startSession(any())).thenAnswer((_) async {});
    when(() => graphqlService.endSession()).thenAnswer((_) async => sessionChanges.add(null));
    when(() => viewerRepo.me()).thenAnswer((_) async => _user());
  });

  tearDown(() => sessionChanges.close());

  Future<void> pumpApp(WidgetTester tester, {ThemeModeStore themeModeStore = const ThemeModeStore(null)}) async {
    await tester.pumpWidget(AppProviders(authRepo: authRepo, viewerRepo: viewerRepo, themeModeStore: themeModeStore, child: const MyApp()));
    await tester.pumpAndSettle();
  }

  Brightness appBrightness(WidgetTester tester) => Theme.of(tester.element(find.byType(Scaffold).first)).brightness;

  Finder codeField() => find.descendant(of: find.byKey(const Key("oneTimePasswordCodeField")), matching: find.byType(EditableText));

  testWidgets("opens the login without a stored session", (tester) async {
    when(() => graphqlService.restoreSession()).thenAnswer((_) async => null);

    await pumpApp(tester);

    expect(find.byType(LoginScreen), findsOneWidget);
  });

  testWidgets("opens home with who is signed in with a stored session", (tester) async {
    when(() => graphqlService.restoreSession()).thenAnswer((_) async => _session());

    await pumpApp(tester);

    expect(find.text("Paula Fahrgast\nchristian.froh+fahrgast@googlemail.com"), findsOneWidget);
  });

  testWidgets("names the roles of who is signed in under name and email", (tester) async {
    when(() => graphqlService.restoreSession()).thenAnswer((_) async => _session());
    when(() => viewerRepo.me()).thenAnswer(
      (_) async => const User(id: "u-2", email: "christian.froh+disponent@googlemail.com", name: "Anja Petersen", roles: [Role.platformAdmin, Role.dispatcher]),
    );

    await pumpApp(tester);

    expect(find.text("Anja Petersen\nchristian.froh+disponent@googlemail.com\nPlatform admin, Dispatcher in the dispatch centre"), findsOneWidget);
  });

  testWidgets("shows the username of who signs in without an email", (tester) async {
    when(() => graphqlService.restoreSession()).thenAnswer((_) async => _session());
    when(() => viewerRepo.me()).thenAnswer((_) async => const User(id: "u-4", name: "Erika Krüger", username: "erikakrueger", roles: [Role.driver]));

    await pumpApp(tester);

    expect(tester.widget<Text>(find.byKey(const Key("homeViewer"))).data, "Erika Krüger\nerikakrueger\nDriver");
  });

  testWidgets("shows the email alone while who is signed in has no name and no role", (tester) async {
    when(() => graphqlService.restoreSession()).thenAnswer((_) async => _session());
    when(() => viewerRepo.me()).thenAnswer((_) async => const User(id: "u-3", email: "christian.froh+fahrgast@googlemail.com"));

    await pumpApp(tester);

    expect(tester.widget<Text>(find.byKey(const Key("homeViewer"))).data, "christian.froh+fahrgast@googlemail.com");
  });

  testWidgets("shows the demo service area on home", (tester) async {
    when(() => graphqlService.restoreSession()).thenAnswer((_) async => _session());

    await pumpApp(tester);

    final map = tester.widget<RuviaAreaMap>(find.byType(RuviaAreaMap));
    expect(map.areas.map((area) => area.type), [RuviaMapAreaType.regular, RuviaMapAreaType.faulty]);
    expect(map.points, [const RuviaMapPoint(latitude: 53.41, longitude: 12.03)]);
  });

  testWidgets("starts in the theme kept on the device, whatever the device's own", (tester) async {
    tester.platformDispatcher.platformBrightnessTestValue = Brightness.light;
    addTearDown(tester.platformDispatcher.clearPlatformBrightnessTestValue);
    SharedPreferences.setMockInitialValues({"ruvia_theme_mode": "dark"});
    when(() => graphqlService.restoreSession()).thenAnswer((_) async => null);

    await pumpApp(tester, themeModeStore: await ThemeModeStore.open());

    expect(appBrightness(tester), Brightness.dark);
  });

  testWidgets("turns dark from home and keeps the choice", (tester) async {
    tester.platformDispatcher.platformBrightnessTestValue = Brightness.light;
    addTearDown(tester.platformDispatcher.clearPlatformBrightnessTestValue);
    SharedPreferences.setMockInitialValues({});
    when(() => graphqlService.restoreSession()).thenAnswer((_) async => _session());
    await pumpApp(tester, themeModeStore: await ThemeModeStore.open());
    expect(appBrightness(tester), Brightness.light);

    await tester.tap(find.byKey(const Key("themeMode-dark")));
    await tester.pumpAndSettle();

    expect(appBrightness(tester), Brightness.dark);
    expect((await ThemeModeStore.open()).read(), ThemeMode.dark);
  });

  testWidgets("speaks the device's language on home", (tester) async {
    tester.platformDispatcher.localesTestValue = const [Locale("de")];
    addTearDown(tester.platformDispatcher.clearLocalesTestValue);
    when(() => graphqlService.restoreSession()).thenAnswer((_) async => _session());

    await pumpApp(tester);

    expect(find.text("Angemeldet"), findsOneWidget);
    expect(find.text("Abmelden"), findsOneWidget);
  });

  testWidgets("signs in by email and code, and goes home", (tester) async {
    when(() => graphqlService.restoreSession()).thenAnswer((_) async => null);
    when(() => authRepo.requestSignInCode(any())).thenAnswer((_) async => DateTime(2026, 12, 10, 10, 10));
    when(() => authRepo.signIn(email: "christian.froh+fahrgast@googlemail.com", code: "123456")).thenAnswer((_) async => _session());
    await pumpApp(tester);

    await tester.enterText(find.byKey(const Key("loginEmailField")), "christian.froh+fahrgast@googlemail.com");
    await tester.tap(find.byKey(const Key("loginSendCodeButton")));
    await tester.pumpAndSettle();
    expect(find.byType(OneTimePasswordScreen), findsOneWidget);

    await tester.enterText(codeField(), "123456");
    await tester.pumpAndSettle();

    expect(find.byType(HomeScreen), findsOneWidget);
    expect(find.text("Paula Fahrgast\nchristian.froh+fahrgast@googlemail.com"), findsOneWidget);
  });

  testWidgets("keeps to the login when the code step is opened without a code sent", (tester) async {
    when(() => graphqlService.restoreSession()).thenAnswer((_) async => null);
    await pumpApp(tester);

    routerConfig.goNamed(AppRoutes.oneTimePassword.name);
    await tester.pumpAndSettle();

    expect(find.byType(LoginScreen), findsOneWidget);
    expect(find.byType(OneTimePasswordScreen), findsNothing);
  });

  testWidgets("keeps a signed-in user away from the login", (tester) async {
    when(() => graphqlService.restoreSession()).thenAnswer((_) async => _session());
    await pumpApp(tester);

    routerConfig.goNamed(AppRoutes.login.name);
    await tester.pumpAndSettle();

    expect(find.byType(HomeScreen), findsOneWidget);
  });

  testWidgets("goes back from the code to the email, keeping it", (tester) async {
    when(() => graphqlService.restoreSession()).thenAnswer((_) async => null);
    when(() => authRepo.requestSignInCode(any())).thenAnswer((_) async => DateTime(2026, 12, 10, 10, 10));
    await pumpApp(tester);
    await tester.enterText(find.byKey(const Key("loginEmailField")), "a@b.de");
    await tester.tap(find.byKey(const Key("loginSendCodeButton")));
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const Key("oneTimePasswordChangeEmailButton")));
    await tester.pumpAndSettle();

    expect(find.byType(OneTimePasswordScreen), findsNothing);
    expect(find.text("a@b.de"), findsOneWidget);
  });

  testWidgets("signs out and goes back to the login", (tester) async {
    when(() => graphqlService.restoreSession()).thenAnswer((_) async => _session());
    when(() => authRepo.signOut()).thenAnswer((_) async => true);
    await pumpApp(tester);

    await tester.tap(find.byKey(const Key("homeLogoutButton")));
    await tester.pumpAndSettle();

    expect(find.byType(LoginScreen), findsOneWidget);
    expect(find.textContaining("Your session has ended"), findsNothing);
  });

  testWidgets("keeps the used code step closed after signing in and out", (tester) async {
    when(() => graphqlService.restoreSession()).thenAnswer((_) async => null);
    when(() => authRepo.requestSignInCode(any())).thenAnswer((_) async => DateTime(2026, 12, 10, 10, 10));
    when(() => authRepo.signIn(email: "a@b.de", code: "123456")).thenAnswer((_) async => _session());
    when(() => authRepo.signOut()).thenAnswer((_) async => true);
    await pumpApp(tester);
    await tester.enterText(find.byKey(const Key("loginEmailField")), "a@b.de");
    await tester.tap(find.byKey(const Key("loginSendCodeButton")));
    await tester.pumpAndSettle();
    await tester.enterText(codeField(), "123456");
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key("homeLogoutButton")));
    await tester.pumpAndSettle();

    routerConfig.goNamed(AppRoutes.oneTimePassword.name);
    await tester.pumpAndSettle();

    expect(find.byType(LoginScreen), findsOneWidget);
    expect(find.byType(OneTimePasswordScreen), findsNothing);
  });

  testWidgets("goes back to the login with a notice when the session runs out", (tester) async {
    when(() => graphqlService.restoreSession()).thenAnswer((_) async => _session());
    await pumpApp(tester);

    // The stream was opened in setUp, outside the test's fake clock: let it deliver.
    sessionChanges.add(null);
    await tester.runAsync(pumpEventQueue);
    await tester.pumpAndSettle();

    expect(find.byType(LoginScreen), findsOneWidget);
    expect(find.textContaining("Your session has ended"), findsOneWidget);
  });
}

Session _session() =>
    Session(accessToken: "access-1", accessTokenExpiresAt: DateTime(2026, 12, 10, 10, 15), refreshToken: "refresh-1", expiresAt: DateTime(2027, 2, 8, 10));

User _user() => const User(id: "u-1", email: "christian.froh+fahrgast@googlemail.com", name: "Paula Fahrgast");
