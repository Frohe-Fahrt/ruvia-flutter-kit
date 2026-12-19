import "package:flutter/material.dart";
import "package:flutter_test/flutter_test.dart";
import "package:ruvia_kit/ruvia_kit.dart";
import "package:ruvia_kit/testing.dart";

import "../../helpers/screen_test_harness.dart";

void main() {
  group("RuviaLogo", () {
    for (final (mode, theme, colors) in [("light", themeData, RuviaColors.light), ("dark", darkThemeData, RuviaColors.dark)]) {
      testWidgets("writes RU in ink and VIA in green in the $mode theme", (tester) async {
        await pumpComponent(tester, const RuviaLogo(), theme: theme);

        final text = tester.widget<Text>(find.byType(Text)).textSpan! as TextSpan;
        final parts = text.children!.cast<TextSpan>();
        expect(parts.map((part) => part.text), ["RU", "VIA"]);
        expect(parts.map((part) => part.style?.color ?? text.style!.color), [colors.ink, colors.green]);
      });
    }

    testWidgets("is set in Poppins Bold with tightened spacing", (tester) async {
      await pumpComponent(tester, const RuviaLogo(fontSize: 40));

      final style = (tester.widget<Text>(find.byType(Text)).textSpan! as TextSpan).style!;
      expect(style.fontFamily, RuviaFonts.bold);
      expect(style.fontSize, 40);
      expect(style.letterSpacing, closeTo(-0.8, 0.0001));
    });

    testWidgets("reads as one word to a screen reader", (tester) async {
      final semantics = tester.ensureSemantics();
      await pumpComponent(tester, const RuviaLogo());

      expect(find.bySemanticsLabel("RUVIA"), findsOneWidget);
      semantics.dispose();
    });
  });

  group("accessibility", () {
    testWidgets("passes the accessibility checks in light and dark, and with text at 200 %", (tester) async {
      await expectAccessibleInEveryMode(tester, (theme) => pumpComponent(tester, const RuviaLogo(), theme: theme));
    });
  });
}
