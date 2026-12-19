import "package:flutter/material.dart";
import "package:flutter_test/flutter_test.dart";
import "package:ruvia_kit/ruvia_kit.dart";
import "package:ruvia_kit/testing.dart";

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
      expect(painterOf(tester).outline, const Color(0xFF7C88A1));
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

    testWidgets("paints a star given filled, then outlined 1.4 wide on a grid of 24", (tester) async {
      await pumpComponent(tester, const RuviaStar(kind: RuviaStarKind.filled, size: 120));

      expect(
        find.descendant(of: find.byType(RuviaStar), matching: find.byType(CustomPaint)),
        paints
          ..path(color: const Color(0xFFB87E00), style: PaintingStyle.fill, includes: const [Offset(60, 60)])
          ..path(color: const Color(0xFFB87E00), style: PaintingStyle.stroke, strokeWidth: 7),
      );
    });

    testWidgets("paints a star not given as an outline only", (tester) async {
      await pumpComponent(tester, const RuviaStar(kind: RuviaStarKind.empty, size: 120));

      expect(
        find.descendant(of: find.byType(RuviaStar), matching: find.byType(CustomPaint)),
        paints..path(color: const Color(0xFF7C88A1), style: PaintingStyle.stroke, strokeWidth: 7),
      );
      expect(find.descendant(of: find.byType(RuviaStar), matching: find.byType(CustomPaint)), isNot(paints..path(style: PaintingStyle.fill)));
    });

    testWidgets("says nothing to a screen reader", (tester) async {
      final semantics = tester.ensureSemantics();
      await pumpComponent(tester, const RuviaStar(kind: RuviaStarKind.filled));

      expect(find.bySemanticsLabel(RegExp("Stern")), findsNothing);
      semantics.dispose();
    });
  });

  group("StarPainter", () {
    testWidgets("paints the fill and the outline each in its own colour", (tester) async {
      await pumpComponent(
        tester,
        const CustomPaint(
          size: Size.square(24),
          painter: StarPainter(fill: Color(0xFF2F9A74), outline: Color(0xFF1B2A4A)),
        ),
      );

      expect(
        find.byType(CustomPaint).last,
        paints
          ..path(color: const Color(0xFF2F9A74), style: PaintingStyle.fill)
          ..path(color: const Color(0xFF1B2A4A), style: PaintingStyle.stroke),
      );
    });

    test("repaints only when a colour changes", () {
      const painter = StarPainter(fill: Color(0xFFB87E00), outline: Color(0xFFB87E00));

      expect(painter.shouldRepaint(const StarPainter(fill: Color(0xFFB87E00), outline: Color(0xFFB87E00))), isFalse);
      expect(painter.shouldRepaint(const StarPainter(fill: null, outline: Color(0xFFB87E00))), isTrue);
      expect(painter.shouldRepaint(const StarPainter(fill: Color(0xFFB87E00), outline: Color(0xFF7C88A1))), isTrue);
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
              RuviaStar(kind: RuviaStarKind.filled),
              RuviaStar(kind: RuviaStarKind.outlined),
              RuviaStar(kind: RuviaStarKind.empty),
            ],
          ),
          theme: theme,
        ),
      );
    });
  });
}
