import "package:flutter/material.dart";
import "package:flutter_test/flutter_test.dart";
import "package:ruvia_kit/ruvia_kit.dart";
import "package:ruvia_kit/testing.dart";

import "../../helpers/screen_test_harness.dart";

void main() {
  group("RuviaVehicleDot", () {
    for (final (mode, theme, colors) in [("light", themeData, RuviaColors.light), ("dark", darkThemeData, RuviaColors.dark)]) {
      testWidgets("is the ride vehicle's badge, gold with a navy bus, at the vehicle's size in the $mode theme", (tester) async {
        await pumpComponent(tester, const RuviaVehicleDot(), theme: theme);

        expect(tester.getSize(find.byType(RuviaVehicleDot)), const Size(RuviaSize.vehicle, RuviaSize.vehicle));
        final disc = tester.widget<Container>(find.byType(Container)).decoration! as BoxDecoration;
        expect(disc.color, colors.gold);
        expect(disc.boxShadow, [BoxShadow(color: colors.surface, spreadRadius: 2)]);
        expect(find.descendant(of: find.byType(RuviaVehicleDot), matching: find.byType(CustomPaint)), paints..path(color: colors.navy));
      });
    }
  });

  group("accessibility", () {
    testWidgets("passes the accessibility checks in light and dark, and with text at 200 %", (tester) async {
      await expectAccessibleInEveryMode(tester, (theme) => pumpComponent(tester, const RuviaVehicleDot(), theme: theme));
    });
  });
}
