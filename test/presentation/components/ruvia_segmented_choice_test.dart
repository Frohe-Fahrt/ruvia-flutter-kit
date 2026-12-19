import "package:flutter/material.dart";
import "package:flutter_test/flutter_test.dart";
import "package:ruvia_kit/ruvia_kit.dart";
import "package:ruvia_kit/testing.dart";

import "../../helpers/screen_test_harness.dart";

void main() {
  Future<List<String>> pumpChoice(WidgetTester tester, {String selected = "a", bool enabled = true, ThemeData? theme, double width = 560}) async {
    final chosen = <String>[];
    await pumpComponent(
      tester,
      SizedBox(
        width: width,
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

    testWidgets("takes its colours from the dark theme", (tester) async {
      await pumpChoice(tester, theme: darkThemeData);

      expect(decorationOf(tester, "first").color, RuviaColors.dark.surface);
    });
  });

  group("RuviaSegmentedChoice, side by side or one below the other", () {
    Future<void> pumpLabels(WidgetTester tester, List<String> labels, {required double width}) {
      return pumpComponent(
        tester,
        SizedBox(
          width: width,
          child: RuviaSegmentedChoice<String>(
            label: "Abfahrt oder Ankunft",
            options: [for (final label in labels) RuviaSegmentedChoiceOption(value: label, label: label, key: Key(label))],
            selected: labels.first,
            onChanged: (_) {},
          ),
        ),
      );
    }

    // The width a label takes on one line, in the weight of a segment chosen.
    double chosenWidth(String label) {
      final painter = TextPainter(
        text: TextSpan(
          text: label,
          style: themeData.textTheme.labelLarge?.copyWith(fontFamily: RuviaFonts.semiBold),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      addTearDown(painter.dispose);
      return painter.width;
    }

    testWidgets("sets the options side by side while every label fits its share", (tester) async {
      await pumpChoice(tester);

      expect(tester.getTopLeft(find.byKey(const Key("second"))).dy, tester.getTopLeft(find.byKey(const Key("first"))).dy);
      expect(tester.getTopLeft(find.byKey(const Key("second"))).dx, greaterThan(tester.getTopLeft(find.byKey(const Key("first"))).dx));
    });

    testWidgets("sets the options one below the other, each across the track, where a label does not fit its share", (tester) async {
      await pumpChoice(tester, width: 320);

      expect(tester.getTopLeft(find.byKey(const Key("second"))).dy, greaterThan(tester.getBottomLeft(find.byKey(const Key("first"))).dy));
      expect(tester.getSize(find.byKey(const Key("first"))).width, 320 - 2 * RuviaSpacing.space1);
      expect(tester.getSize(find.byKey(const Key("second"))).width, 320 - 2 * RuviaSpacing.space1);
      expectTextWhole(tester, find.byType(RuviaSegmentedChoice<String>));
    });

    testWidgets("measures the widest label in the chosen weight with the room at its sides: side by side with a pixel to spare, below a pixel short", (
      tester,
    ) async {
      await useRuviaFonts(tester);
      const labels = ["Abfahrt", "Ankunft"];
      final widest = labels.map(chosenWidth).reduce((widest, width) => widest > width ? widest : width);
      // The track's room around the segments, two shares and the gap between them.
      final fitting = 2 * RuviaSpacing.space1 + 2 * (widest + 2 * RuviaSpacing.space2) + RuviaSpacing.space1;

      await pumpLabels(tester, labels, width: fitting + 1);
      expect(tester.getTopLeft(find.byKey(const Key("Ankunft"))).dy, tester.getTopLeft(find.byKey(const Key("Abfahrt"))).dy);

      await pumpLabels(tester, labels, width: fitting - 1);
      expect(tester.getTopLeft(find.byKey(const Key("Ankunft"))).dy, greaterThan(tester.getTopLeft(find.byKey(const Key("Abfahrt"))).dy));
    });

    testWidgets("wraps a label longer than the track, as high as its lines need", (tester) async {
      await pumpLabels(tester, ["Mit E-Mail-Adresse und Code", "Mit Benutzername und Passwort"], width: 140);

      expect(tester.takeException(), isNull);
      expect(tester.getSize(find.byKey(const Key("Mit Benutzername und Passwort"))).height, greaterThan(RuviaSize.controlSmall));
      expectTextWhole(tester, find.byType(RuviaSegmentedChoice<String>));
    });

    testWidgets("answers its height to a page that fills the screen, which asks before it lays out", (tester) async {
      await pumpComponent(
        tester,
        CustomScrollView(
          slivers: [
            SliverFillRemaining(
              hasScrollBody: false,
              child: Column(
                children: [
                  RuviaSegmentedChoice<String>(
                    label: "Anmelden mit",
                    options: const [
                      RuviaSegmentedChoiceOption(value: "a", label: "Mit E-Mail", key: Key("first")),
                      RuviaSegmentedChoiceOption(value: "b", label: "Mit Benutzername", key: Key("second")),
                    ],
                    selected: "a",
                    onChanged: (_) {},
                  ),
                ],
              ),
            ),
          ],
        ),
      );

      expect(tester.takeException(), isNull);
      expect(find.byKey(const Key("second")), findsOneWidget);
    });

    testWidgets("takes the width of its options side by side as its widest, and of its widest word as its narrowest", (tester) async {
      await pumpChoice(tester);
      final segments = tester.renderObject<RenderBox>(find.byKey(const Key("first"))).parent! as RenderBox;
      final first = tester.renderObject<RenderBox>(find.byKey(const Key("first")));
      final second = tester.renderObject<RenderBox>(find.byKey(const Key("second")));
      final widest = chosenWidth("Mit Benutzername") + 2 * RuviaSpacing.space2;

      expect(segments.getMaxIntrinsicWidth(double.infinity), closeTo(2 * widest + RuviaSpacing.space1, 0.01));
      expect(segments.getMinIntrinsicWidth(double.infinity), second.getMinIntrinsicWidth(double.infinity));
      expect(segments.getMinIntrinsicHeight(widest), first.getMinIntrinsicHeight(widest) + RuviaSpacing.space1 + second.getMinIntrinsicHeight(widest));
      expect(segments.getMaxIntrinsicHeight(1000), second.getMaxIntrinsicHeight(1000));
    });

    testWidgets("sets the first option at the right in a right-to-left text", (tester) async {
      await pumpComponent(
        tester,
        Directionality(
          textDirection: TextDirection.rtl,
          child: SizedBox(
            width: 560,
            child: RuviaSegmentedChoice<String>(
              label: "Anmelden mit",
              options: const [
                RuviaSegmentedChoiceOption(value: "a", label: "Mit E-Mail", key: Key("first")),
                RuviaSegmentedChoiceOption(value: "b", label: "Mit Benutzername", key: Key("second")),
              ],
              selected: "a",
              onChanged: (_) {},
            ),
          ),
        ),
      );

      expect(tester.getTopLeft(find.byKey(const Key("first"))).dx, greaterThan(tester.getTopLeft(find.byKey(const Key("second"))).dx));
    });

    testWidgets("shows an empty track without options", (tester) async {
      await pumpComponent(
        tester,
        SizedBox(
          width: 280,
          child: RuviaSegmentedChoice<String>(label: "Anmelden mit", options: const [], selected: "a", onChanged: (_) {}),
        ),
      );

      expect(tester.takeException(), isNull);
      expect(find.byType(RuviaSegmentedChoice<String>), findsOneWidget);
    });

    testWidgets("shows light, dark and system whole with text at 200 % in the width of a menu", (tester) async {
      await useRuviaFonts(tester);
      useLargeText(tester);
      await pumpLabels(tester, ["Hell", "Dunkel", "System"], width: 280);

      expect(tester.getTopLeft(find.byKey(const Key("System"))).dy, greaterThan(tester.getTopLeft(find.byKey(const Key("Dunkel"))).dy));
      expectTextWhole(tester, find.byType(RuviaSegmentedChoice<String>));
    });
  });

  group("accessibility", () {
    testWidgets("passes the accessibility checks in light and dark, and with text at 200 %", (tester) async {
      await expectAccessibleInEveryMode(tester, (theme) => pumpChoice(tester, theme: theme));
    });
  });
}
