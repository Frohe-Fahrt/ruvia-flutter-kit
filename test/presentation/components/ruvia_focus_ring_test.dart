import "package:flutter/material.dart";
import "package:flutter/services.dart";
import "package:flutter_test/flutter_test.dart";
import "package:ruvia_kit/ruvia_kit.dart";

import "../../helpers/screen_test_harness.dart";

void main() {
  const colors = RuviaColors.light;
  final ring = find.byKey(const Key("ruviaFocusRing"));

  BoxDecoration decorationOf(WidgetTester tester) => tester.widget<DecoratedBox>(ring).decoration as BoxDecoration;

  Widget button(String label) => SizedBox(
    width: 120,
    height: 40,
    child: TextButton(onPressed: () {}, child: Text(label)),
  );

  group("RuviaFocusRing", () {
    testWidgets("draws a primary ring 2 px off its child while the keyboard focuses a widget in it", (tester) async {
      await pumpComponent(tester, RuviaFocusRing(borderRadius: BorderRadius.circular(8), child: button("Buchen")));
      expect(ring, findsNothing);

      await tester.sendKeyEvent(LogicalKeyboardKey.tab);
      await tester.pump();

      expect((decorationOf(tester).border! as Border).top, BorderSide(color: colors.primary, width: 2));
      expect(decorationOf(tester).borderRadius, BorderRadius.circular(12));
      expect(tester.getRect(ring), tester.getRect(find.byType(TextButton)).inflate(4));
    });

    testWidgets("rings only the child that holds the focus, and is no stop of its own", (tester) async {
      await pumpComponent(
        tester,
        Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            RuviaFocusRing(borderRadius: BorderRadius.circular(8), child: button("Buchen")),
            RuviaFocusRing(borderRadius: BorderRadius.circular(8), child: button("Später")),
          ],
        ),
      );

      await tester.sendKeyEvent(LogicalKeyboardKey.tab);
      await tester.pump();
      expect(tester.getRect(ring).center, tester.getRect(find.text("Buchen")).center);

      await tester.sendKeyEvent(LogicalKeyboardKey.tab);
      await tester.pump();
      expect(tester.getRect(ring).center, tester.getRect(find.text("Später")).center);
    });

    testWidgets("hides the ring once a tap takes over from the keyboard", (tester) async {
      await pumpComponent(tester, RuviaFocusRing(borderRadius: BorderRadius.circular(8), child: button("Buchen")));
      await tester.sendKeyEvent(LogicalKeyboardKey.tab);
      await tester.pump();
      expect(ring, findsOneWidget);

      await tester.tapAt(const Offset(10, 10));
      await tester.pump();

      expect(FocusManager.instance.primaryFocus?.context?.findAncestorWidgetOfExactType<TextButton>(), isNotNull);
      expect(ring, findsNothing);
    });

    testWidgets("with ofAncestor follows the focus of the nearest focus above it", (tester) async {
      await pumpComponent(
        tester,
        InkWell(
          onTap: () {},
          child: RuviaFocusRing.ofAncestor(borderRadius: BorderRadius.circular(16), child: const SizedBox(width: 64, height: 32)),
        ),
      );
      expect(ring, findsNothing);

      await tester.sendKeyEvent(LogicalKeyboardKey.tab);
      await tester.pump();

      expect(tester.getSize(ring), const Size(72, 40));
      expect(decorationOf(tester).borderRadius, BorderRadius.circular(20));
    });
  });

  group("side", () {
    testWidgets("rings a button's own edge while the keyboard focuses it, and is the given side otherwise", (tester) async {
      const otherwise = BorderSide(color: Colors.teal);
      Widget iconButton(String tooltip) => IconButton(
        key: Key(tooltip),
        onPressed: () {},
        tooltip: tooltip,
        icon: const Icon(Icons.add),
        style: ButtonStyle(side: RuviaFocusRing.side(colors, otherwise: otherwise)),
      );
      await pumpComponent(tester, Row(mainAxisSize: MainAxisSize.min, children: [iconButton("Mehr"), iconButton("Weniger")]));
      BorderSide sideOf(String tooltip) {
        final material = tester.widget<Material>(find.descendant(of: find.byKey(Key(tooltip)), matching: find.byType(Material)));
        return (material.shape! as OutlinedBorder).side;
      }

      expect(sideOf("Mehr"), otherwise);

      await tester.sendKeyEvent(LogicalKeyboardKey.tab);
      await tester.pump();
      expect(sideOf("Mehr"), BorderSide(color: colors.primary, width: 2));
      expect(sideOf("Weniger"), otherwise);

      await tester.sendKeyEvent(LogicalKeyboardKey.tab);
      await tester.pump();
      expect(sideOf("Mehr"), otherwise);
      expect(sideOf("Weniger"), BorderSide(color: colors.primary, width: 2));

      await tester.tap(find.byKey(const Key("Weniger")));
      await tester.pump();
      expect(sideOf("Weniger"), otherwise);
    });
  });
}
