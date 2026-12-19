import "package:flutter/material.dart";
import "package:flutter_test/flutter_test.dart";
import "package:ruvia_kit/ruvia_kit.dart";
import "package:ruvia_kit/testing.dart";

import "../../helpers/screen_test_harness.dart";

void main() {
  Future<List<String>> pumpChoice(WidgetTester tester, {String selected = "a", bool enabled = true, ThemeData? theme}) async {
    final chosen = <String>[];
    await pumpComponent(
      tester,
      SizedBox(
        width: 320,
        child: RuviaSegmentedChoice<String>(
          label: "Anmelden mit",
          options: const [
            RuviaSegmentedChoiceOption(value: "a", label: "Mit E-Mail", key: Key("first")),
            RuviaSegmentedChoiceOption(value: "b", label: "Mit Benutzername", key: Key("second")),
          ],
          selected: selected,
          enabled: enabled,
          onChanged: chosen.add,
        ),
      ),
      theme: theme,
    );
    return chosen;
  }

  BoxDecoration decorationOf(WidgetTester tester, String key) =>
      tester.widget<DecoratedBox>(find.descendant(of: find.byKey(Key(key)), matching: find.byType(DecoratedBox)).first).decoration as BoxDecoration;

  group("RuviaSegmentedChoice", () {
    testWidgets("marks the option chosen, raised on the track", (tester) async {
      await pumpChoice(tester, selected: "b");

      expect(tester.getSemantics(find.byKey(const Key("second"))), isSemantics(isSelected: true, isButton: true, isInMutuallyExclusiveGroup: true));
      expect(tester.getSemantics(find.byKey(const Key("first"))), isSemantics(isSelected: false, isButton: true, isInMutuallyExclusiveGroup: true));
      expect(decorationOf(tester, "second").color, RuviaColors.light.surface);
      expect(decorationOf(tester, "first").color, isNull);
      expect(decorationOf(tester, "second").boxShadow, RuviaColors.light.shadowCard);
      expect(decorationOf(tester, "first").boxShadow, isNull);
      expect(tester.widget<Text>(find.text("Mit Benutzername")).style?.color, RuviaColors.light.ink);
      expect(tester.widget<Text>(find.text("Mit E-Mail")).style?.color, RuviaColors.light.inkMuted);
    });

    testWidgets("gives each option the same width and the small control height", (tester) async {
      await pumpChoice(tester);

      expect(tester.getSize(find.byKey(const Key("first"))).width, tester.getSize(find.byKey(const Key("second"))).width);
      expect(tester.getSize(find.byKey(const Key("first"))).height, RuviaSize.controlSmall);
    });

    testWidgets("passes on the option tapped", (tester) async {
      final chosen = await pumpChoice(tester);

      await tester.tap(find.text("Mit Benutzername"));

      expect(chosen, ["b"]);
    });

    testWidgets("passes on nothing when the chosen option is tapped again", (tester) async {
      final chosen = await pumpChoice(tester);

      await tester.tap(find.text("Mit E-Mail"));

      expect(chosen, isEmpty);
    });

    testWidgets("passes on nothing while disabled", (tester) async {
      final chosen = await pumpChoice(tester, enabled: false);

      await tester.tap(find.text("Mit Benutzername"));

      expect(chosen, isEmpty);
    });

    testWidgets("names the choice for a screen reader", (tester) async {
      await pumpChoice(tester);

      expect(find.bySemanticsLabel("Anmelden mit"), findsOneWidget);
    });

    testWidgets("cuts a label too long for its segment instead of overflowing", (tester) async {
      await pumpComponent(
        tester,
        SizedBox(
          width: 200,
          child: RuviaSegmentedChoice<String>(
            label: "Anmelden mit",
            options: const [
              RuviaSegmentedChoiceOption(value: "a", label: "Mit E-Mail-Adresse und Code"),
              RuviaSegmentedChoiceOption(value: "b", label: "Mit Benutzername und Passwort"),
            ],
            selected: "a",
            onChanged: (_) {},
          ),
        ),
      );

      expect(tester.takeException(), isNull);
      expect(tester.widget<Text>(find.text("Mit Benutzername und Passwort")).overflow, TextOverflow.ellipsis);
    });

    testWidgets("takes its colours from the dark theme", (tester) async {
      await pumpChoice(tester, theme: darkThemeData);

      expect(decorationOf(tester, "first").color, RuviaColors.dark.surface);
    });
  });

  group("accessibility", () {
    testWidgets("passes the accessibility checks in light and dark, and with text at 200 %", (tester) async {
      await expectAccessibleInEveryMode(tester, (theme) => pumpChoice(tester, theme: theme));
    });
  });
}
