import "package:flutter/material.dart";
import "package:flutter_test/flutter_test.dart";
import "package:ruvia_kit/ruvia_kit.dart";
import "package:ruvia_kit/testing.dart";

import "../../helpers/screen_test_harness.dart";

void main() {
  group("RuviaVehicleDot", () {
    BoxDecoration decorationOf(WidgetTester tester, Finder finder) => tester.widget<Container>(finder).decoration! as BoxDecoration;

    for (final (mode, theme, colors) in [("light", themeData, RuviaColors.light), ("dark", darkThemeData, RuviaColors.dark)]) {
      testWidgets("is a gold dot with an ink centre and a ring in the surface colour in the $mode theme", (tester) async {
        await pumpComponent(tester, const RuviaVehicleDot(), theme: theme);

        expect(tester.getSize(find.byType(RuviaVehicleDot)), const Size(RuviaSize.vehicle, RuviaSize.vehicle));
        final dot = decorationOf(tester, find.byType(Container).first);
        expect(dot.color, colors.gold);
        expect(dot.shape, BoxShape.circle);
        expect(dot.boxShadow, [BoxShadow(color: colors.surface, spreadRadius: 3)]);
        expect(decorationOf(tester, find.byType(Container).last).color, colors.ink);
        expect(tester.getSize(find.byType(Container).last), const Size(6, 6));
      });
    }
  });

  group("accessibility", () {
    testWidgets("passes the accessibility checks in light and dark, and with text at 200 %", (tester) async {
      await expectAccessibleInEveryMode(tester, (theme) => pumpComponent(tester, const RuviaVehicleDot(), theme: theme));
    });
  });
}
