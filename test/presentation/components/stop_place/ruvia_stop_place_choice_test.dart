import "package:flutter/material.dart";
import "package:flutter/services.dart";
import "package:flutter_test/flutter_test.dart";
import "package:ruvia_kit/ruvia_kit.dart";
import "package:ruvia_kit/testing.dart";

import "../../../helpers/screen_test_harness.dart";

NearbyStopPlace _nearby(String id, String name, {StopPlaceKind kind = StopPlaceKind.stop, int walkMetres = 280, int walkSeconds = 202}) {
  return NearbyStopPlace(
    stopPlace: StopPlace(id: id, name: name, kind: kind, latitude: 53.4321, longitude: 11.1877),
    walkMetres: walkMetres,
    walkSeconds: walkSeconds,
  );
}

void main() {
  group("RuviaStopPlaceChoice", () {
    final market = _nearby("sp-1", "Hagenow, Markt");
    final corner = _nearby("sp-2", "Lange Straße/Ecke Kirchstraße", kind: StopPlaceKind.virtualStop, walkMetres: 350, walkSeconds: 252);
    final school = _nearby("sp-3", "Hagenow, Schulzentrum", walkMetres: 460, walkSeconds: 330);

    Radio<String> radioOf(WidgetTester tester, String id) {
      return tester.widget<Radio<String>>(find.descendant(of: find.byKey(Key("stopPlaceChoice-$id")), matching: find.byType(Radio<String>)));
    }

    testWidgets("lists each stop place under the title in the order given, with its sign, its kind and the walk to it", (tester) async {
      await pumpComponent(tester, RuviaStopPlaceChoice(title: "Einstieg an der Haltestelle", stopPlaces: [market, corner, school], onChanged: (_) {}));

      expect(find.text("Einstieg an der Haltestelle"), findsOneWidget);
      expect(find.text("Hagenow, Markt"), findsOneWidget);
      expect(find.text("Haltestelle · 280 m, 4 Min. zu Fuß"), findsOneWidget);
      expect(find.text("Virtuelle Haltestelle · 350 m, 5 Min. zu Fuß"), findsOneWidget);
      expect(find.text("Haltestelle · 460 m, 6 Min. zu Fuß"), findsOneWidget);
      final rows = [
        for (final id in ["sp-1", "sp-2", "sp-3"]) tester.getTopLeft(find.byKey(Key("stopPlaceChoice-$id"))).dy,
      ];
      expect(rows, orderedEquals([...rows]..sort()));
      expect(tester.widgetList<RuviaStopPlaceSign>(find.byType(RuviaStopPlaceSign)).map((sign) => sign.kind), [
        StopPlaceKind.stop,
        StopPlaceKind.virtualStop,
        StopPlaceKind.stop,
      ]);
      expect(find.byType(Divider), findsNWidgets(2));
    });

    testWidgets("marks the stop place chosen, and no other", (tester) async {
      await pumpComponent(
        tester,
        RuviaStopPlaceChoice(title: "Einstieg an der Haltestelle", stopPlaces: [market, corner], selectedId: "sp-2", onChanged: (_) {}),
      );

      final group = tester.widget<RadioGroup<String>>(find.byType(RadioGroup<String>));
      expect(group.groupValue, "sp-2");
      expect(radioOf(tester, "sp-1").value, "sp-1");
      expect(radioOf(tester, "sp-2").value, "sp-2");
    });

    testWidgets("marks none without a stop place chosen", (tester) async {
      await pumpComponent(tester, RuviaStopPlaceChoice(title: "Einstieg an der Haltestelle", stopPlaces: [market, corner], onChanged: (_) {}));

      expect(tester.widget<RadioGroup<String>>(find.byType(RadioGroup<String>)).groupValue, isNull);
    });

    testWidgets("chooses a stop place on a tap on its row or on its radio", (tester) async {
      final chosen = <NearbyStopPlace>[];
      await pumpComponent(
        tester,
        RuviaStopPlaceChoice(title: "Einstieg an der Haltestelle", stopPlaces: [market, corner, school], selectedId: "sp-1", onChanged: chosen.add),
      );

      await tester.tap(find.text("Hagenow, Schulzentrum"));
      await tester.tap(find.descendant(of: find.byKey(const Key("stopPlaceChoice-sp-2")), matching: find.byType(Radio<String>)));

      expect(chosen, [school, corner]);
    });

    testWidgets("takes one stop of Tab, rings the row of the radio the keyboard focuses, and moves the choice with the arrow keys", (tester) async {
      final chosen = <NearbyStopPlace>[];
      await pumpComponent(
        tester,
        Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            RuviaStopPlaceChoice(title: "Einstieg an der Haltestelle", stopPlaces: [market, corner, school], selectedId: "sp-1", onChanged: chosen.add),
            TextButton(onPressed: () {}, child: const Text("Weiter")),
          ],
        ),
      );
      Rect rowOf(String id) => tester.getRect(find.byKey(Key("stopPlaceChoice-$id")));

      await tester.sendKeyEvent(LogicalKeyboardKey.tab);
      await tester.pump();
      expect(tester.getRect(find.byKey(const Key("ruviaFocusRing"))).center, rowOf("sp-1").center);
      expect(
        tester.getRect(find.byKey(const Key("ruviaFocusRing"))).top,
        greaterThanOrEqualTo(tester.getRect(find.text("Einstieg an der Haltestelle")).bottom),
      );

      await tester.sendKeyEvent(LogicalKeyboardKey.arrowDown);
      await tester.pump();
      expect(chosen, [corner]);
      expect(tester.getRect(find.byKey(const Key("ruviaFocusRing"))).center, rowOf("sp-2").center);

      await tester.sendKeyEvent(LogicalKeyboardKey.tab);
      await tester.pump();
      expect(find.byKey(const Key("ruviaFocusRing")), findsNothing);
      expect(Focus.of(tester.element(find.text("Weiter"))).hasPrimaryFocus, isTrue);
    });

    testWidgets("takes no tap while it is not enabled", (tester) async {
      final chosen = <NearbyStopPlace>[];
      await pumpComponent(
        tester,
        RuviaStopPlaceChoice(title: "Einstieg an der Haltestelle", stopPlaces: [market, corner], onChanged: chosen.add, enabled: false),
      );

      await tester.tap(find.text("Hagenow, Markt"));
      await tester.tap(find.descendant(of: find.byKey(const Key("stopPlaceChoice-sp-2")), matching: find.byType(Radio<String>)));

      expect(chosen, isEmpty);
      expect(radioOf(tester, "sp-1").enabled, isFalse);
    });

    testWidgets("shows nothing without stop places", (tester) async {
      await pumpComponent(tester, RuviaStopPlaceChoice(title: "Einstieg an der Haltestelle", stopPlaces: const [], onChanged: (_) {}));

      expect(find.text("Einstieg an der Haltestelle"), findsNothing);
      expect(find.byType(RadioGroup<String>), findsNothing);
    });

    testWidgets("is one radio for a screen reader per stop place, named by the stop place and its walk, within the titled group", (tester) async {
      final semantics = tester.ensureSemantics();
      await pumpComponent(
        tester,
        RuviaStopPlaceChoice(title: "Einstieg an der Haltestelle", stopPlaces: [market, corner], selectedId: "sp-1", onChanged: (_) {}),
      );

      expect(
        tester.getSemantics(find.byKey(const Key("stopPlaceChoice-sp-1"))),
        matchesSemantics(
          label: "Hagenow, Markt\nHaltestelle · 280 m, 4 Min. zu Fuß",
          isInMutuallyExclusiveGroup: true,
          hasCheckedState: true,
          isChecked: true,
          hasEnabledState: true,
          isEnabled: true,
          isFocusable: true,
          hasTapAction: true,
          hasFocusAction: true,
        ),
      );
      expect(tester.getSemantics(find.byType(RuviaStopPlaceChoice)).label, "Einstieg an der Haltestelle");
      semantics.dispose();
    });
  });

  group("accessibility", () {
    testWidgets("passes the accessibility checks in light and dark, and with text at 200 %", (tester) async {
      final market = _nearby("sp-1", "Hagenow, Markt");
      final corner = _nearby("sp-2", "Lange Straße/Ecke Kirchstraße", kind: StopPlaceKind.virtualStop, walkMetres: 350, walkSeconds: 252);

      await expectAccessibleInEveryMode(
        tester,
        (theme) => pumpComponent(
          tester,
          SingleChildScrollView(
            child: SizedBox(
              width: 360,
              child: RuviaStopPlaceChoice(title: "Einstieg an der Haltestelle", stopPlaces: [market, corner], selectedId: "sp-1", onChanged: (_) {}),
            ),
          ),
          theme: theme,
        ),
      );
    });
  });
}
