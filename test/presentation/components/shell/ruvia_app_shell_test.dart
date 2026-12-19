import "package:flutter/material.dart";
import "package:flutter/services.dart";
import "package:flutter_localizations/flutter_localizations.dart";
import "package:flutter_test/flutter_test.dart";
import "package:ruvia_kit/ruvia_kit.dart";
import "package:ruvia_kit/testing.dart";

const _items = [
  RuviaShellItem(name: "shifts", icon: Icons.event_available_outlined, label: "Schichten"),
  RuviaShellItem(name: "rides", icon: Icons.receipt_long_outlined, label: "Meine Fahrten"),
  RuviaShellItem(name: "account", icon: Icons.person_outline, label: "Konto"),
];

/// Shows the shell over three pages and switches between them as the shell asks.
class _Parts extends StatefulWidget {
  final int initialIndex;
  final List<int> selections;

  const _Parts({required this.initialIndex, required this.selections});

  @override
  State<_Parts> createState() => _PartsState();
}

class _PartsState extends State<_Parts> {
  late int _index = widget.initialIndex;

  @override
  Widget build(BuildContext context) {
    return RuviaAppShell(
      items: _items,
      currentIndex: _index,
      onSelected: (index) {
        widget.selections.add(index);
        setState(() => _index = index);
      },
      // The page says, by its key, how far the status bar reaches into it.
      child: Builder(builder: (context) => Text("${_items[_index].name} page", key: ValueKey(MediaQuery.paddingOf(context).top))),
    );
  }
}

void main() {
  late List<int> selections;

  setUp(() => selections = []);

  Future<void> pumpShell(
    WidgetTester tester, {
    Size size = const Size(390, 844),
    int index = 0,
    double textScale = 1,
    Locale locale = const Locale("de"),
  }) async {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(
      MediaQuery.withClampedTextScaling(
        minScaleFactor: textScale,
        maxScaleFactor: textScale,
        child: MaterialApp(
          theme: themeData,
          locale: locale,
          supportedLocales: RuviaKitLocalizations.supportedLocales,
          localizationsDelegates: const [
            RuviaKitLocalizations.delegate,
            GlobalMaterialLocalizations.delegate,
            GlobalWidgetsLocalizations.delegate,
            GlobalCupertinoLocalizations.delegate,
          ],
          home: _Parts(initialIndex: index, selections: selections),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  group("on a phone", () {
    testWidgets("shows the navigation at the bottom, 80 px high, without the top bar", (tester) async {
      await pumpShell(tester);

      final bar = tester.getRect(find.byKey(const Key("shellBottomNavigation")));
      expect(bar.bottom, 844);
      expect(bar.height, 80);
      expect(find.byKey(const Key("shellTopBar")), findsNothing);
      expect(find.text("Schichten"), findsOneWidget);
      expect(find.text("Meine Fahrten"), findsOneWidget);
      expect(find.text("Konto"), findsOneWidget);
    });

    testWidgets("marks the part shown", (tester) async {
      await pumpShell(tester, index: 2);

      expect(tester.widget<NavigationBar>(find.byType(NavigationBar)).selectedIndex, 2);
      expect(find.text("account page"), findsOneWidget);
    });

    testWidgets("tells which part was chosen, the one shown too", (tester) async {
      await pumpShell(tester);

      await tester.tap(find.text("Konto"));
      await tester.pumpAndSettle();
      await tester.tap(find.text("Konto"));
      await tester.pumpAndSettle();

      expect(selections, [2, 2]);
      expect(find.text("account page"), findsOneWidget);
    });

    testWidgets("leaves the status bar's room to the page, which has no bar above it", (tester) async {
      tester.view.padding = const FakeViewPadding(top: 24);
      addTearDown(tester.view.resetPadding);

      await pumpShell(tester);

      expect(find.byKey(const ValueKey(24.0)), findsOneWidget);
    });

    testWidgets("rings the indicator of the part the keyboard focuses, the part shown too", (tester) async {
      await pumpShell(tester);
      final ring = find.byKey(const Key("ruviaFocusRing"));
      expect(ring, findsNothing);

      await tester.sendKeyEvent(LogicalKeyboardKey.tab);
      await tester.pump();
      final indicator = find.descendant(of: find.byKey(const Key("shellNav-shifts")), matching: find.byType(NavigationIndicator));
      expect(tester.getRect(ring), tester.getRect(indicator).inflate(RuviaFocusRing.outset));

      await tester.sendKeyEvent(LogicalKeyboardKey.tab);
      await tester.pump();
      expect(tester.getSize(ring), const Size(72, 40));
      expect(tester.getRect(ring).center, tester.getCenter(find.descendant(of: find.byKey(const Key("shellNav-rides")), matching: find.byType(Icon))));
    });

    testWidgets("is a phone up to 599 px", (tester) async {
      await pumpShell(tester, size: const Size(599, 844));

      expect(find.byType(NavigationBar), findsOneWidget);
    });
  });

  group("in a wide window", () {
    testWidgets("shows the logo and the navigation in a 64 px bar on top, and no bar at the bottom", (tester) async {
      await pumpShell(tester, size: const Size(1440, 900));

      final bar = tester.getRect(find.byKey(const Key("shellTopBar")));
      expect(bar.top, 0);
      expect(bar.height, RuviaAppShell.topBarHeight);
      expect(find.byType(RuviaLogo), findsOneWidget);
      expect(find.byType(NavigationBar), findsNothing);
      expect(tester.getRect(find.byKey(const Key("shellNav-account"))).right, 1440 - RuviaSpacing.space8);
      expect(tester.getRect(find.text("shifts page")).top, greaterThanOrEqualTo(RuviaAppShell.topBarHeight));
    });

    testWidgets("starts at 600 px, with the narrower margin below 1280 px", (tester) async {
      await pumpShell(tester, size: const Size(600, 800));

      expect(find.byKey(const Key("shellTopBar")), findsOneWidget);
      expect(tester.getRect(find.byKey(const Key("shellNav-account"))).right, 600 - RuviaSpacing.space6);
    });

    testWidgets("has the wider margin from 1280 px on", (tester) async {
      await pumpShell(tester, size: const Size(1279, 800));
      expect(tester.getRect(find.byKey(const Key("shellNav-account"))).right, 1279 - RuviaSpacing.space6);

      await pumpShell(tester, size: const Size(1280, 800));
      expect(tester.getRect(find.byKey(const Key("shellNav-account"))).right, 1280 - RuviaSpacing.space8);
    });

    testWidgets("keeps the page clear of the status bar, which the bar on top covers", (tester) async {
      tester.view.padding = const FakeViewPadding(top: 24);
      addTearDown(tester.view.resetPadding);

      await pumpShell(tester, size: const Size(1440, 900));

      expect(find.byKey(const ValueKey(0.0)), findsOneWidget);
      expect(tester.getRect(find.byKey(const Key("shellTopBar"))).height, 24 + RuviaAppShell.topBarHeight);
    });

    testWidgets("marks the part shown with the soft mint", (tester) async {
      await pumpShell(tester, size: const Size(1440, 900), index: 2);

      Color? colorOf(String name) => tester.widget<Material>(find.ancestor(of: find.byKey(Key("shellNav-$name")), matching: find.byType(Material)).first).color;
      expect(colorOf("account"), RuviaColors.light.mintSoft);
      expect(colorOf("shifts"), Colors.transparent);
      expect(tester.getSemantics(find.byKey(const Key("shellNav-account"))), isSemantics(isSelected: true));
      expect(tester.getSemantics(find.byKey(const Key("shellNav-shifts"))), isSemantics(isSelected: false));
    });

    testWidgets("fits the parts beside the logo in the narrowest wide window, with large text", (tester) async {
      await pumpShell(tester, size: const Size(600, 800), textScale: 1.5);

      expect(tester.takeException(), isNull);
      expect(tester.getRect(find.byKey(const Key("shellNav-account"))).right, lessThanOrEqualTo(600));
      expect(tester.getRect(find.byKey(const Key("shellNav-shifts"))).left, greaterThanOrEqualTo(tester.getRect(find.byType(RuviaLogo)).right));
    });

    testWidgets("rings the part the keyboard focuses", (tester) async {
      await pumpShell(tester, size: const Size(1440, 900));

      await tester.sendKeyEvent(LogicalKeyboardKey.tab);
      await tester.pump();

      final link = find.ancestor(of: find.byKey(const Key("shellNav-shifts")), matching: find.byType(Material)).first;
      expect(tester.getRect(find.byKey(const Key("ruviaFocusRing"))), tester.getRect(link).inflate(RuviaFocusRing.outset));
      final ring = tester.widget<DecoratedBox>(find.byKey(const Key("ruviaFocusRing"))).decoration as BoxDecoration;
      expect(ring.borderRadius, BorderRadius.circular(RuviaSize.controlSmall / 2 + RuviaFocusRing.outset));
    });

    testWidgets("tells which part was chosen", (tester) async {
      await pumpShell(tester, size: const Size(1440, 900));

      await tester.tap(find.byKey(const Key("shellNav-rides")));
      await tester.pumpAndSettle();

      expect(selections, [1]);
      expect(find.text("rides page"), findsOneWidget);
    });

    for (final (locale, label) in [(const Locale("de"), "Hauptnavigation"), (const Locale("en"), "Main navigation")]) {
      testWidgets("names the navigation for a screen reader in ${locale.languageCode}", (tester) async {
        final semantics = tester.ensureSemantics();
        await pumpShell(tester, size: const Size(1440, 900), locale: locale);

        expect(find.bySemanticsLabel(label), findsOneWidget);
        semantics.dispose();
      });
    }
  });

  group("accessibility", () {
    testWidgets("passes the accessibility checks in light and dark, and with text at 200 %", (tester) async {
      for (final size in [const Size(390, 844), const Size(1280, 800)]) {
        tester.view.physicalSize = size;
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.reset);

        await expectAccessibleInEveryMode(
          tester,
          (theme) => tester.pumpWidget(
            MaterialApp(
              theme: theme,
              locale: const Locale("de"),
              supportedLocales: RuviaKitLocalizations.supportedLocales,
              localizationsDelegates: const [
                RuviaKitLocalizations.delegate,
                GlobalMaterialLocalizations.delegate,
                GlobalWidgetsLocalizations.delegate,
                GlobalCupertinoLocalizations.delegate,
              ],
              home: _Parts(initialIndex: 1, selections: selections),
            ),
          ),
        );
      }
    });
  });
}
