import "package:flutter/material.dart";
import "package:flutter/services.dart";
import "package:flutter_test/flutter_test.dart";
import "package:ruvia_kit/ruvia_kit.dart";
import "package:ruvia_kit/testing.dart";

import "helpers/screen_test_harness.dart";

void main() {
  Future<void> expectFails(WidgetTester tester, String guideline) async {
    await expectLater(() => expectAccessible(tester), throwsA(isA<TestFailure>().having((failure) => failure.message, "message", contains(guideline))));
  }

  group("expectAccessible", () {
    testWidgets("passes buttons, fields and text of the theme", (tester) async {
      await pumpComponent(
        tester,
        Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text("Parchim, Lindenstraße 3"),
            RuviaButton.primary(label: "Buchen", onPressed: () {}),
            IconButton(icon: const Icon(Icons.close), tooltip: "Schließen", onPressed: () {}),
          ],
        ),
      );

      await expectAccessible(tester);
    });

    testWidgets("fails a tap target without a label", (tester) async {
      await pumpComponent(tester, IconButton(icon: const Icon(Icons.close), onPressed: () {}));

      await expectFails(tester, "Tappable widgets should have a semantic label");
    });

    testWidgets("fails a tap target the keyboard cannot reach", (tester) async {
      await pumpComponent(tester, GestureDetector(onTap: () {}, child: const Text("Abbrechen")));

      await expectFails(tester, "Tappable widgets take the keyboard's focus");
    });

    testWidgets("fails a long-press target the keyboard cannot reach", (tester) async {
      await pumpComponent(tester, GestureDetector(onLongPress: () {}, child: const Text("Abbrechen")));

      await expectFails(tester, "Tappable widgets take the keyboard's focus");
    });

    testWidgets("passes a part of a row the screen reader hears as one, which the row's focus reaches", (tester) async {
      await pumpComponent(
        tester,
        MergeSemantics(
          child: InkWell(
            onTap: () {},
            child: Semantics(container: true, onTap: () {}, child: const Text("Rollator")),
          ),
        ),
      );

      await expectAccessible(tester);
    });

    testWidgets("fails a tap target that hides its focus from a screen reader", (tester) async {
      await pumpComponent(
        tester,
        Semantics(
          button: true,
          label: "Abbrechen",
          onTap: () {},
          excludeSemantics: true,
          child: InkWell(onTap: () {}, child: const Text("Abbrechen")),
        ),
      );

      await expectFails(tester, "Tappable widgets take the keyboard's focus");
    });

    testWidgets("passes a modal barrier, which Escape closes", (tester) async {
      await pumpComponent(
        tester,
        Builder(
          builder: (context) => TextButton(
            onPressed: () => showModalBottomSheet<void>(context: context, builder: (_) => const Text("Beginn")),
            child: const Text("Öffnen"),
          ),
        ),
      );
      await tester.tap(find.text("Öffnen"));
      await tester.pumpAndSettle();

      await expectAccessible(tester);
    });

    testWidgets("passes a sheet's drag handle, since Escape closes the sheet", (tester) async {
      await pumpComponent(
        tester,
        Builder(
          builder: (context) => TextButton(
            onPressed: () => showModalBottomSheet<void>(context: context, showDragHandle: true, builder: (_) => const Text("Störung melden")),
            child: const Text("Öffnen"),
          ),
        ),
      );
      await tester.tap(find.text("Öffnen"));
      await tester.pumpAndSettle();

      await expectAccessible(tester);
      await tester.sendKeyEvent(LogicalKeyboardKey.escape);
      await tester.pumpAndSettle();
      expect(find.text("Störung melden"), findsNothing);
    });

    testWidgets("fails a tap target named otherwise than the drag handle", (tester) async {
      await pumpComponent(tester, Semantics(label: "Schließen?", onTap: () {}, container: true, child: const SizedBox.square(dimension: 48)));

      await expectFails(tester, "Tappable widgets take the keyboard's focus");
    });

    testWidgets("fails text below a contrast of 4.5:1", (tester) async {
      await pumpComponent(tester, Text("Abfahrt 06:12", style: TextStyle(color: RuviaColors.light.lineStrong)));

      await expectFails(tester, "Text contrast should follow WCAG guidelines");
    });

    testWidgets("passes the logo, whose brand colour WCAG asks no contrast of", (tester) async {
      await pumpComponent(tester, const RuviaLogo());

      await expectAccessible(tester);
    });
  });

  group("expectAccessibleInEveryMode", () {
    for (final (mode, ink) in [("light", Palette.inkDark), ("dark", Palette.inkLight)]) {
      testWidgets("fails a screen whose text does not read in the $mode theme", (tester) async {
        // Text in one theme's fixed ink: it reads on that theme's background only.
        await expectLater(
          () => expectAccessibleInEveryMode(
            tester,
            (theme) => pumpComponent(
              tester,
              Text("Abfahrt 06:12", style: TextStyle(color: ink)),
              theme: theme,
            ),
          ),
          throwsA(isA<TestFailure>()),
        );
      });
    }

    testWidgets("builds the screen with text at 100 %, then at 100 % again, then at 200 %", (tester) async {
      final scales = <double>[];

      await expectAccessibleInEveryMode(tester, (theme) async {
        await pumpComponent(tester, const Text("Fahrt"), theme: theme);
        scales.add(MediaQuery.textScalerOf(tester.element(find.text("Fahrt"))).scale(10) / 10);
      });

      expect(scales, [1.0, 1.0, 2.0]);
    });

    testWidgets("fails a screen whose text overflows at 200 %", (tester) async {
      await expectAccessibleInEveryMode(
        tester,
        (theme) => pumpComponent(
          tester,
          const SizedBox(width: 200, height: 20, child: Row(children: [Text("Lindenstraße")])),
          theme: theme,
        ),
      );

      expect(tester.takeException(), isFlutterError);
    });
  });

  group("useLargeText", () {
    testWidgets("doubles the text until the test ends", (tester) async {
      // Tear-downs run last first, so this one sees the text after useLargeText's.
      addTearDown(() => expect(tester.platformDispatcher.textScaleFactor, 1));
      useLargeText(tester);
      await pumpComponent(tester, const Text("Fahrt"));

      expect(MediaQuery.textScalerOf(tester.element(find.text("Fahrt"))).scale(14), 28);
    });
  });
}
