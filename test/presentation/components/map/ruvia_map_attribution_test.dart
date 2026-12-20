import "package:flutter/material.dart";
import "package:flutter_test/flutter_test.dart";
import "package:ruvia_kit/ruvia_kit.dart";
import "package:ruvia_kit/presentation/components/map/ruvia_map_attribution.dart";
import "package:ruvia_kit/presentation/components/map/ruvia_map_click_shield.dart";
import "package:ruvia_kit/testing.dart";

import "../../../helpers/screen_test_harness.dart";

void main() {
  late List<Uri> opened;

  setUp(() {
    opened = [];
    final original = RuviaMapAttribution.debugOpenLink;
    RuviaMapAttribution.debugOpenLink = (url) async {
      opened.add(url);
      return true;
    };
    addTearDown(() => RuviaMapAttribution.debugOpenLink = original);
  });

  Future<void> pump(WidgetTester tester, {ThemeData? theme}) {
    return pumpComponent(
      tester,
      const SizedBox(
        width: 390,
        child: Align(alignment: Alignment.bottomRight, child: RuviaMapAttribution()),
      ),
      theme: theme,
    );
  }

  Future<void> open(WidgetTester tester) async {
    await tester.tap(find.byTooltip("Kartenquellen zeigen"));
    await tester.pump();
  }

  testWidgets("starts folded, as an (i) that offers the map's sources", (tester) async {
    await pump(tester);

    expect(find.byTooltip("Kartenquellen zeigen"), findsOneWidget);
    expect(find.byIcon(Icons.info_outline), findsOneWidget);
    expect(find.text("OpenStreetMap"), findsNothing);
    expect(find.byKey(const Key("mapAttributionCredits")), findsNothing);
  });

  testWidgets("opens the credit of OpenFreeMap, OpenMapTiles and OpenStreetMap, then folds it away again", (tester) async {
    await pump(tester);

    await open(tester);

    expect(find.text("OpenFreeMap"), findsOneWidget);
    expect(find.text("©"), findsOneWidget);
    expect(find.text("OpenMapTiles"), findsOneWidget);
    expect(find.text("Daten von"), findsOneWidget);
    expect(find.text("OpenStreetMap"), findsOneWidget);
    expect(find.byTooltip("Kartenquellen ausblenden"), findsOneWidget);

    await tester.tap(find.byTooltip("Kartenquellen ausblenden"));
    await tester.pump();

    expect(find.text("OpenStreetMap"), findsNothing);
    expect(find.byTooltip("Kartenquellen zeigen"), findsOneWidget);
  });

  testWidgets("keeps the (i) at its right end, where the credit closes again", (tester) async {
    await pump(tester);
    final folded = tester.getBottomRight(find.byIcon(Icons.info_outline));

    await open(tester);

    expect(tester.getBottomRight(find.byIcon(Icons.info_outline)), folded);
    expect(tester.getTopRight(find.byKey(const Key("mapAttributionCredits"))).dx, lessThan(tester.getTopLeft(find.byIcon(Icons.info_outline)).dx));
  });

  testWidgets("keeps its clicks from the map below, folded and open", (tester) async {
    await pump(tester);
    final shield = find.byType(RuviaMapClickShield);
    expect(find.descendant(of: shield, matching: find.byKey(const Key("mapAttributionButton"))), findsOneWidget);
    expect(tester.widget<RuviaMapClickShield>(shield).intercepting, isTrue);

    await open(tester);

    expect(find.descendant(of: shield, matching: find.byKey(const Key("mapAttributionCredits"))), findsOneWidget);
    expect(find.descendant(of: shield, matching: find.byKey(const Key("mapAttributionButton"))), findsOneWidget);
  });

  testWidgets("opens the page of each name", (tester) async {
    await pump(tester);
    await open(tester);

    await tester.tap(find.text("OpenFreeMap"));
    await tester.tap(find.text("OpenMapTiles"));
    await tester.tap(find.text("OpenStreetMap"));

    expect(opened, [Uri.parse("https://openfreemap.org"), Uri.parse("https://openmaptiles.org"), Uri.parse("https://www.openstreetmap.org/copyright")]);
  });

  testWidgets("names each source a link for screen readers", (tester) async {
    final handle = tester.ensureSemantics();
    await pump(tester);
    await open(tester);

    expect(tester.getSemantics(find.text("OpenStreetMap")), isSemantics(isLink: true, hasTapAction: true));
    handle.dispose();
  });

  testWidgets("takes the dark theme's colours, so it turns dark with the map", (tester) async {
    await pump(tester, theme: darkThemeData);
    await open(tester);

    final credits = tester.widget<Container>(find.byKey(const Key("mapAttributionCredits")));
    expect((credits.decoration! as BoxDecoration).color, RuviaColors.dark.surface);
    final button = tester.widget<Material>(find.byKey(const Key("mapAttributionButton")));
    expect(button.color, RuviaColors.dark.surface);
    expect(tester.widget<Text>(find.text("Daten von")).style?.color, RuviaColors.dark.inkMuted);
  });

  group("accessibility", () {
    testWidgets("passes the accessibility checks in light and dark, and with text at 200 %", (tester) async {
      await expectAccessibleInEveryMode(tester, (theme) async {
        await pump(tester, theme: theme);
        final show = find.byTooltip("Kartenquellen zeigen");
        if (show.evaluate().isNotEmpty) await tester.tap(show);
        await tester.pump();
      });
    });
  });
}
