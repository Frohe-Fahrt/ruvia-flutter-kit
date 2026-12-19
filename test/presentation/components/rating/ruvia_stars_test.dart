import "package:flutter/material.dart";
import "package:flutter_test/flutter_test.dart";
import "package:ruvia_kit/ruvia_kit.dart";
import "package:ruvia_kit/testing.dart";

import "../../../helpers/screen_test_harness.dart";

void main() {
  List<RuviaStarKind> kindsOf(WidgetTester tester) => [for (final star in tester.widgetList<RuviaStar>(find.byType(RuviaStar))) star.kind];

  group("RuviaStars", () {
    testWidgets("fills the first stars of five", (tester) async {
      await pumpComponent(tester, const RuviaStars(stars: 2));

      expect(kindsOf(tester), [RuviaStarKind.filled, RuviaStarKind.filled, RuviaStarKind.empty, RuviaStarKind.empty, RuviaStarKind.empty]);
    });

    testWidgets("fills all five of a rating of five", (tester) async {
      await pumpComponent(tester, const RuviaStars(stars: 5));

      expect(kindsOf(tester), List.filled(5, RuviaStarKind.filled));
    });

    testWidgets("fills none of a rating of none", (tester) async {
      await pumpComponent(tester, const RuviaStars(stars: 0));

      expect(kindsOf(tester), List.filled(5, RuviaStarKind.empty));
    });

    testWidgets("draws each star at its size, 18 unless given", (tester) async {
      await pumpComponent(tester, const Column(mainAxisSize: MainAxisSize.min, children: [RuviaStars(stars: 3), RuviaStars(stars: 3, size: 24)]));

      expect(tester.widgetList<RuviaStar>(find.byType(RuviaStar)).map((star) => star.size), [...List.filled(5, 18.0), ...List.filled(5, 24.0)]);
    });

    testWidgets("tells a screen reader the stars of five", (tester) async {
      final semantics = tester.ensureSemantics();
      await pumpComponent(tester, const RuviaStars(stars: 4));

      expect(tester.getSemantics(find.byType(RuviaStars)), matchesSemantics(label: "4 von 5 Sternen", isImage: true));
      semantics.dispose();
    });

    testWidgets("tells a screen reader in English when the app is", (tester) async {
      final semantics = tester.ensureSemantics();
      await pumpLocalizedScreen(
        tester,
        const Scaffold(body: Center(child: RuviaStars(stars: 1))),
        locale: const Locale("en"),
      );

      expect(find.bySemanticsLabel("1 of 5 stars"), findsOneWidget);
      semantics.dispose();
    });
  });

  group("accessibility", () {
    testWidgets("passes the accessibility checks in light and dark, and with text at 200 %", (tester) async {
      await expectAccessibleInEveryMode(tester, (theme) => pumpComponent(tester, const RuviaStars(stars: 3), theme: theme));
    });
  });
}
