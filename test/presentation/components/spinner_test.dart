import "package:flutter/material.dart";
import "package:flutter_test/flutter_test.dart";
import "package:ruvia_kit/ruvia_kit.dart";
import "package:ruvia_kit/testing.dart";

import "../../helpers/screen_test_harness.dart";

void main() {
  group("Spinner", () {
    for (final (name, spinner, size) in [
      ("page", const Spinner.page(), 24.0),
      ("button", const Spinner.button(), 29.0),
      ("inline", const Spinner.inline(), 20.0),
    ]) {
      testWidgets("$name is $size square with a 2 px stroke", (tester) async {
        await pumpComponent(tester, spinner);

        expect(tester.getSize(find.byType(Spinner)), Size(size, size));
        expect(tester.widget<CircularProgressIndicator>(find.byType(CircularProgressIndicator)).strokeWidth, 2);
      });
    }

    testWidgets("page and inline draw in primary, button in on-primary", (tester) async {
      await pumpComponent(tester, const Column(children: [Spinner.page(), Spinner.inline(), Spinner.button()]));

      final colors = tester.widgetList<CircularProgressIndicator>(find.byType(CircularProgressIndicator)).map((indicator) => indicator.valueColor!.value);
      expect(colors, [RuviaColors.light.primary, RuviaColors.light.primary, RuviaColors.light.onPrimary]);
    });

    testWidgets("takes the colour it is given", (tester) async {
      await pumpComponent(tester, const Spinner.button(color: Palette.gold));

      expect(tester.widget<CircularProgressIndicator>(find.byType(CircularProgressIndicator)).valueColor!.value, Palette.gold);
    });
  });

  group("accessibility", () {
    testWidgets("passes the accessibility checks in light and dark, and with text at 200 %", (tester) async {
      await expectAccessibleInEveryMode(
        tester,
        (theme) => pumpComponent(
          tester,
          const Column(mainAxisSize: MainAxisSize.min, children: [Spinner.page(), Spinner.inline(), RuviaFieldSpinner()]),
          theme: theme,
        ),
      );
    });
  });
}
