import "package:flutter/material.dart";
import "package:flutter_test/flutter_test.dart";
import "package:ruvia_kit/ruvia_kit.dart";
import "package:ruvia_kit/testing.dart";

import "../../helpers/screen_test_harness.dart";

void main() {
  group("RuviaCard", () {
    for (final (mode, theme, colors) in [("light", themeData, RuviaColors.light), ("dark", darkThemeData, RuviaColors.dark)]) {
      testWidgets("lies on the surface with the card's corners and shadow in the $mode theme", (tester) async {
        await pumpComponent(tester, const RuviaCard(children: [Text("one")]), theme: theme);

        final decoration = tester.widget<Container>(find.byType(Container)).decoration! as BoxDecoration;
        expect(decoration.color, colors.surface);
        expect(decoration.borderRadius, BorderRadius.circular(RuviaRadius.lg));
        expect(decoration.boxShadow, colors.shadowCard);
      });
    }

    testWidgets("stacks its children 16 px apart, 16 px inside its edge", (tester) async {
      await pumpComponent(
        tester,
        const RuviaCard(
          children: [
            SizedBox(key: Key("one"), height: 20),
            SizedBox(key: Key("two"), height: 20),
          ],
        ),
      );

      final card = tester.getRect(find.byType(RuviaCard));
      final one = tester.getRect(find.byKey(const Key("one")));
      final two = tester.getRect(find.byKey(const Key("two")));
      expect(one.top - card.top, RuviaSpacing.space4);
      expect(one.left - card.left, RuviaSpacing.space4);
      expect(card.right - one.right, RuviaSpacing.space4);
      expect(two.top - one.bottom, RuviaSpacing.space4);
      expect(card.bottom - two.bottom, RuviaSpacing.space4);
    });

    testWidgets("stacks them as far apart as asked", (tester) async {
      await pumpComponent(
        tester,
        const RuviaCard(
          spacing: RuviaSpacing.space2,
          children: [
            SizedBox(key: Key("one"), height: 20),
            SizedBox(key: Key("two"), height: 20),
          ],
        ),
      );

      expect(tester.getRect(find.byKey(const Key("two"))).top - tester.getRect(find.byKey(const Key("one"))).bottom, RuviaSpacing.space2);
    });
  });

  group("accessibility", () {
    testWidgets("passes the accessibility checks in light and dark, and with text at 200 %", (tester) async {
      await expectAccessibleInEveryMode(
        tester,
        (theme) => pumpComponent(tester, const RuviaCard(children: [Text("ID 2612-0001"), Text("Parchim, Lindenstraße 3")]), theme: theme),
      );
    });
  });
}
