import "package:flutter/material.dart";
import "package:flutter_test/flutter_test.dart";
import "package:ruvia_kit/ruvia_kit.dart";
import "package:ruvia_kit/testing.dart";

import "../../../helpers/screen_test_harness.dart";

void main() {
  group("RuviaStopPlaceSign", () {
    Finder painting() => find.descendant(of: find.byType(RuviaStopPlaceSign), matching: find.byType(CustomPaint));

    for (final (mode, theme, colors) in [("light", themeData, RuviaColors.light), ("dark", darkThemeData, RuviaColors.dark)]) {
      testWidgets("is a disc in the stop colour with an H for a stop in the $mode theme", (tester) async {
        await pumpComponent(tester, const RuviaStopPlaceSign(kind: StopPlaceKind.stop, size: 24), theme: theme);

        expect(
          painting(),
          paints
            ..circle(x: 12, y: 12, radius: 10.5, color: colors.stop)
            ..line(p1: const Offset(8.5, 7), p2: const Offset(8.5, 17), color: colors.onStop)
            ..line(p1: const Offset(15.5, 7), p2: const Offset(15.5, 17), color: colors.onStop)
            ..line(p1: const Offset(8.5, 12), p2: const Offset(15.5, 12), color: colors.onStop),
        );
      });

      testWidgets("is a ring in the stop colour around the surface for a virtual stop in the $mode theme", (tester) async {
        await pumpComponent(tester, const RuviaStopPlaceSign(kind: StopPlaceKind.virtualStop, size: 24), theme: theme);

        expect(
          painting(),
          paints
            ..circle(x: 12, y: 12, radius: 8, color: colors.surface, style: PaintingStyle.fill)
            ..circle(x: 12, y: 12, radius: 8, color: colors.stop, style: PaintingStyle.stroke, strokeWidth: 3),
        );
        expect(painting(), isNot(paints..line()));
      });
    }

    testWidgets("is 22 wide and high, as a small icon with room for its ring", (tester) async {
      await pumpComponent(tester, const RuviaStopPlaceSign(kind: StopPlaceKind.stop));

      expect(tester.getSize(find.byType(RuviaStopPlaceSign)), const Size(22, 22));
    });

    testWidgets("is as large as it is asked to be", (tester) async {
      await pumpComponent(tester, const RuviaStopPlaceSign(kind: StopPlaceKind.stop, size: 48));

      expect(tester.getSize(find.byType(RuviaStopPlaceSign)), const Size(48, 48));
      expect(painting(), paints..circle(x: 24, y: 24, radius: 21));
    });

    testWidgets("says nothing to a screen reader", (tester) async {
      final semantics = tester.ensureSemantics();
      await pumpComponent(tester, const RuviaStopPlaceSign(kind: StopPlaceKind.stop));

      expect(find.descendant(of: find.byType(RuviaStopPlaceSign), matching: find.byType(ExcludeSemantics)), findsOneWidget);
      expect(tester.getSemantics(find.byType(RuviaStopPlaceSign)).label, isEmpty);
      semantics.dispose();
    });
  });

  group("accessibility", () {
    testWidgets("passes the accessibility checks in light and dark, and with text at 200 %", (tester) async {
      await expectAccessibleInEveryMode(
        tester,
        (theme) => pumpComponent(
          tester,
          const Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              RuviaStopPlaceSign(kind: StopPlaceKind.stop),
              RuviaStopPlaceSign(kind: StopPlaceKind.virtualStop),
            ],
          ),
          theme: theme,
        ),
      );
    });
  });
}
