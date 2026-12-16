import "package:flutter/material.dart";
import "package:flutter_test/flutter_test.dart";
import "package:ruvia_kit/ruvia_kit.dart";

import "../../../helpers/screen_test_harness.dart";

void main() {
  StarPainter painterOf(WidgetTester tester) =>
      tester.widget<CustomPaint>(find.descendant(of: find.byType(RuviaStar), matching: find.byType(CustomPaint))).painter! as StarPainter;

  group("RuviaStar", () {
    testWidgets("fills a star given in the star colour", (tester) async {
      await pumpComponent(tester, const RuviaStar(kind: RuviaStarKind.filled));

      expect(painterOf(tester).fill, const Color(0xFFB87E00));
      expect(painterOf(tester).outline, const Color(0xFFB87E00));
    });

    testWidgets("outlines a star not given in grey", (tester) async {
      await pumpComponent(tester, const RuviaStar(kind: RuviaStarKind.empty));

      expect(painterOf(tester).fill, isNull);
      expect(painterOf(tester).outline, const Color(0xFF8590A7));
    });

    testWidgets("outlines a star that stands for stars in the star colour", (tester) async {
      await pumpComponent(tester, const RuviaStar(kind: RuviaStarKind.outlined));

      expect(painterOf(tester).fill, isNull);
      expect(painterOf(tester).outline, const Color(0xFFB87E00));
    });

    testWidgets("fills a star given in gold when dark", (tester) async {
      await pumpComponent(tester, const RuviaStar(kind: RuviaStarKind.filled), theme: darkThemeData);

      expect(painterOf(tester).fill, const Color(0xFFF2B134));
    });

    testWidgets("is as wide and high as its size, 18 unless given", (tester) async {
      await pumpComponent(
        tester,
        const Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            RuviaStar(kind: RuviaStarKind.filled),
            RuviaStar(kind: RuviaStarKind.empty, size: 40),
          ],
        ),
      );

      expect(tester.getSize(find.byType(RuviaStar).first), const Size(18, 18));
      expect(tester.getSize(find.byType(RuviaStar).last), const Size(40, 40));
    });

    testWidgets("says nothing to a screen reader", (tester) async {
      final semantics = tester.ensureSemantics();
      await pumpComponent(tester, const RuviaStar(kind: RuviaStarKind.filled));

      expect(find.bySemanticsLabel(RegExp("Stern")), findsNothing);
      semantics.dispose();
    });
  });

  group("StarPainter", () {
    test("repaints only when a colour changes", () {
      const painter = StarPainter(fill: Color(0xFFB87E00), outline: Color(0xFFB87E00));

      expect(painter.shouldRepaint(const StarPainter(fill: Color(0xFFB87E00), outline: Color(0xFFB87E00))), isFalse);
      expect(painter.shouldRepaint(const StarPainter(fill: null, outline: Color(0xFFB87E00))), isTrue);
      expect(painter.shouldRepaint(const StarPainter(fill: Color(0xFFB87E00), outline: Color(0xFF8590A7))), isTrue);
    });
  });
}
