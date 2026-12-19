import "package:flutter/material.dart";
import "package:flutter/services.dart";
import "package:flutter_test/flutter_test.dart";
import "package:ruvia_kit/ruvia_kit.dart";
import "package:ruvia_kit/testing.dart";

import "../../../helpers/screen_test_harness.dart";

void main() {
  Future<List<int>> pumpChoice(WidgetTester tester, {int? value, bool enabled = true}) async {
    final changes = <int>[];
    await pumpComponent(tester, RuviaStarChoice(value: value, enabled: enabled, onChanged: changes.add));
    return changes;
  }

  List<RuviaStarKind> kindsOf(WidgetTester tester) => [for (final star in tester.widgetList<RuviaStar>(find.byType(RuviaStar))) star.kind];

  group("RuviaStarChoice", () {
    testWidgets("shows five empty stars and no caption while none are given", (tester) async {
      await pumpChoice(tester);

      expect(kindsOf(tester), List.filled(5, RuviaStarKind.empty));
      expect(find.textContaining("von 5 Sternen"), findsNothing);
    });

    testWidgets("fills the stars up to the one given and names them below", (tester) async {
      await pumpChoice(tester, value: 2);

      expect(kindsOf(tester), [RuviaStarKind.filled, RuviaStarKind.filled, RuviaStarKind.empty, RuviaStarKind.empty, RuviaStarKind.empty]);
      expect(find.text("2 von 5 Sternen"), findsOneWidget);
    });

    testWidgets("hands on the stars of the star tapped", (tester) async {
      final changes = await pumpChoice(tester, value: 2);

      await tester.tap(find.byKey(const Key("star-4")));
      await tester.tap(find.byKey(const Key("star-1")));

      expect(changes, [4, 1]);
    });

    testWidgets("hands on the stars of the star a keyboard reaches and presses", (tester) async {
      final changes = await pumpChoice(tester);

      await tester.sendKeyEvent(LogicalKeyboardKey.tab);
      await tester.sendKeyEvent(LogicalKeyboardKey.tab);
      await tester.sendKeyEvent(LogicalKeyboardKey.tab);
      await tester.sendKeyEvent(LogicalKeyboardKey.space);
      await tester.pump();

      expect(changes, [3]);
    });

    testWidgets("hands on nothing when disabled", (tester) async {
      final changes = await pumpChoice(tester, value: 3, enabled: false);

      await tester.tap(find.byKey(const Key("star-5")));

      expect(changes, isEmpty);
    });

    testWidgets("draws stars of 40 on tap targets of 52", (tester) async {
      await pumpChoice(tester);

      expect(tester.getSize(find.byKey(const Key("star-1"))), const Size(52, 52));
      expect(tester.widgetList<RuviaStar>(find.byType(RuviaStar)).map((star) => star.size), List.filled(5, 40.0));
    });

    testWidgets("tells a screen reader each star as one of a group, and which is chosen", (tester) async {
      final semantics = tester.ensureSemantics();
      await pumpChoice(tester, value: 2);

      expect(
        tester.getSemantics(find.byKey(const Key("star-2"))),
        matchesSemantics(
          label: "2 von 5 Sternen",
          hasCheckedState: true,
          isChecked: true,
          isInMutuallyExclusiveGroup: true,
          hasEnabledState: true,
          isEnabled: true,
          hasTapAction: true,
          hasFocusAction: true,
          isFocusable: true,
        ),
      );
      expect(
        tester.getSemantics(find.byKey(const Key("star-3"))),
        matchesSemantics(
          label: "3 von 5 Sternen",
          hasCheckedState: true,
          isChecked: false,
          isInMutuallyExclusiveGroup: true,
          hasEnabledState: true,
          isEnabled: true,
          hasTapAction: true,
          hasFocusAction: true,
          isFocusable: true,
        ),
      );
      expect(find.bySemanticsLabel("2 von 5 Sternen"), findsOneWidget);
      semantics.dispose();
    });

    testWidgets("tells a screen reader the stars are disabled when they are", (tester) async {
      final semantics = tester.ensureSemantics();
      await pumpChoice(tester, value: 2, enabled: false);

      expect(
        tester.getSemantics(find.byKey(const Key("star-1"))),
        matchesSemantics(label: "1 von 5 Sternen", hasCheckedState: true, isInMutuallyExclusiveGroup: true, hasEnabledState: true),
      );
      semantics.dispose();
    });
  });

  group("accessibility", () {
    testWidgets("passes the accessibility checks in light and dark, and with text at 200 %", (tester) async {
      await expectAccessibleInEveryMode(tester, (theme) => pumpComponent(tester, RuviaStarChoice(value: 4, onChanged: (_) {}), theme: theme));
    });
  });
}
