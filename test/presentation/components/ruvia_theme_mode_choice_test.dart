import "package:flutter/material.dart";
import "package:flutter_bloc/flutter_bloc.dart";
import "package:flutter_localizations/flutter_localizations.dart";
import "package:flutter_test/flutter_test.dart";
import "package:maplibre_gl/maplibre_gl.dart";
import "package:ruvia_kit/ruvia_kit.dart";
import "package:ruvia_kit/testing.dart";
import "package:shared_preferences/shared_preferences.dart";

void main() {
  late ThemeModeCubit cubit;

  setUp(() async {
    addTearDown(useMapPlaceholder());
    SharedPreferences.setMockInitialValues({});
    cubit = ThemeModeCubit(themeModeStore: await ThemeModeStore.open());
  });

  tearDown(() => cubit.close());

  /// An app as the RUVIA apps build it: its theme follows the cubit, and a page shows the
  /// choice above a map.
  Future<void> pumpApp(WidgetTester tester, {Locale locale = const Locale("de")}) async {
    await tester.pumpWidget(
      BlocProvider<ThemeModeCubit>.value(
        value: cubit,
        child: BlocBuilder<ThemeModeCubit, ThemeModeState>(
          builder: (context, themeModeState) {
            return MaterialApp(
              theme: themeData,
              darkTheme: darkThemeData,
              themeMode: themeModeState.themeMode,
              locale: locale,
              supportedLocales: RuviaKitLocalizations.supportedLocales,
              localizationsDelegates: const [
                RuviaKitLocalizations.delegate,
                GlobalMaterialLocalizations.delegate,
                GlobalWidgetsLocalizations.delegate,
                GlobalCupertinoLocalizations.delegate,
              ],
              home: const Scaffold(
                body: Column(
                  children: [
                    SizedBox(width: 360, child: RuviaThemeModeChoice()),
                    SizedBox(width: 360, height: 240, child: RuviaAreaMap()),
                  ],
                ),
              ),
            );
          },
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  String mapStyle(WidgetTester tester) => tester.widget<MapLibreMap>(find.byType(MapLibreMap)).styleString;

  void expectSelected(WidgetTester tester, String key, bool selected) => expect(tester.getSemantics(find.byKey(Key(key))), isSemantics(isSelected: selected));

  void usePlatformBrightness(WidgetTester tester, Brightness brightness) {
    tester.platformDispatcher.platformBrightnessTestValue = brightness;
    addTearDown(tester.platformDispatcher.clearPlatformBrightnessTestValue);
  }

  group("RuviaThemeModeChoice", () {
    testWidgets("offers light, dark and the system's theme, and says what the system's means", (tester) async {
      await pumpApp(tester);

      expect(find.text("Hell"), findsOneWidget);
      expect(find.text("Dunkel"), findsOneWidget);
      expect(find.text("System"), findsOneWidget);
      expect(find.text("Mit „System“ richtet sich die App nach Ihrem Gerät: hell oder dunkel, wie Ihr Gerät eingestellt ist."), findsOneWidget);
      expect(find.bySemanticsLabel("Darstellung"), findsOneWidget);
    });

    testWidgets("speaks English in an English app", (tester) async {
      await pumpApp(tester, locale: const Locale("en"));

      expect(find.text("Light"), findsOneWidget);
      expect(find.text("Dark"), findsOneWidget);
      expect(find.text("System"), findsOneWidget);
    });

    testWidgets("marks the system's theme chosen at the start", (tester) async {
      await pumpApp(tester);

      expectSelected(tester, "themeMode-system", true);
      expectSelected(tester, "themeMode-light", false);
      expectSelected(tester, "themeMode-dark", false);
    });

    testWidgets("turns the app and its map dark while the device is light", (tester) async {
      usePlatformBrightness(tester, Brightness.light);
      await pumpApp(tester);
      expect(mapStyle(tester), RuviaAreaMap.lightStyle);

      await tester.tap(find.text("Dunkel"));
      await tester.pumpAndSettle();

      expect(cubit.state.themeMode, ThemeMode.dark);
      expectSelected(tester, "themeMode-dark", true);
      expect(Theme.of(tester.element(find.byType(RuviaThemeModeChoice))).brightness, Brightness.dark);
      expect(mapStyle(tester), RuviaAreaMap.darkStyle);
    });

    testWidgets("turns the app and its map light while the device is dark", (tester) async {
      usePlatformBrightness(tester, Brightness.dark);
      await pumpApp(tester);
      expect(mapStyle(tester), RuviaAreaMap.darkStyle);

      await tester.tap(find.text("Hell"));
      await tester.pumpAndSettle();

      expect(Theme.of(tester.element(find.byType(RuviaThemeModeChoice))).brightness, Brightness.light);
      expect(mapStyle(tester), RuviaAreaMap.lightStyle);
    });

    testWidgets("follows the device again with the system's theme", (tester) async {
      usePlatformBrightness(tester, Brightness.dark);
      await pumpApp(tester);
      await tester.tap(find.text("Hell"));
      await tester.pumpAndSettle();

      await tester.tap(find.text("System"));
      await tester.pumpAndSettle();

      expect(cubit.state.themeMode, ThemeMode.system);
      expect(Theme.of(tester.element(find.byType(RuviaThemeModeChoice))).brightness, Brightness.dark);
      expect(mapStyle(tester), RuviaAreaMap.darkStyle);
    });

    testWidgets("keeps the choice on the device", (tester) async {
      await pumpApp(tester);

      await tester.tap(find.text("Dunkel"));
      await tester.pumpAndSettle();

      expect((await ThemeModeStore.open()).read(), ThemeMode.dark);
    });
  });

  group("accessibility", () {
    testWidgets("passes the accessibility checks in light and dark, and with text at 200 %", (tester) async {
      await expectAccessibleInEveryMode(tester, (theme) async {
        await tester.pumpWidget(
          BlocProvider<ThemeModeCubit>.value(
            value: cubit,
            child: MaterialApp(
              theme: theme,
              locale: const Locale("de"),
              supportedLocales: RuviaKitLocalizations.supportedLocales,
              localizationsDelegates: const [
                RuviaKitLocalizations.delegate,
                GlobalMaterialLocalizations.delegate,
                GlobalWidgetsLocalizations.delegate,
                GlobalCupertinoLocalizations.delegate,
              ],
              home: const Scaffold(body: SizedBox(width: 360, child: RuviaThemeModeChoice())),
            ),
          ),
        );
      });
    });
  });
}
