import "package:flutter/material.dart";
import "package:flutter_test/flutter_test.dart";
import "package:ruvia_kit/ruvia_kit.dart";
import "package:ruvia_kit/testing.dart";

import "../../helpers/screen_test_harness.dart";

void main() {
  Rect rectOf(WidgetTester tester, String label) => tester.getRect(find.ancestor(of: find.text(label), matching: find.byType(RuviaButton)));
  RenderBox renderOf(WidgetTester tester, Finder finder) => tester.renderObject<RenderBox>(finder);

  /// How wide [button] is on its own, hugging its label.
  Future<double> widthAlone(WidgetTester tester, RuviaButton button) async {
    await pumpComponent(tester, button);
    return tester.getSize(find.byType(RuviaButton)).width;
  }

  group("RuviaButtonRow", () {
    testWidgets("puts buttons side by side while their labels fit on one line, as wide as each other for labels as long", (tester) async {
      await pumpComponent(
        tester,
        SizedBox(
          width: 400,
          child: RuviaButtonRow(
            children: [
              RuviaButton.secondary(label: "Ja", onPressed: () {}),
              RuviaButton.primary(label: "Ok", onPressed: () {}),
            ],
          ),
        ),
      );

      final yes = rectOf(tester, "Ja");
      final ok = rectOf(tester, "Ok");
      expect([yes.width, ok.width, ok.left - yes.right, ok.top - yes.top], [196, 196, 8, 0]);
      expect(tester.getSize(find.byType(RuviaButtonRow)), const Size(400, 48));
    });

    testWidgets("shares the room their labels leave equally between the buttons", (tester) async {
      final report = RuviaButton.secondary(label: "Störung melden", icon: Icons.build_outlined, onPressed: () {});
      final alarm = RuviaButton.emergency(label: "Notruf", icon: Icons.warning_amber_rounded, onPressed: () {});
      final reportWidth = await widthAlone(tester, report);
      final alarmWidth = await widthAlone(tester, alarm);

      await pumpComponent(tester, SizedBox(width: 600, child: RuviaButtonRow(children: [report, alarm])));

      final extra = (600 - 8 - reportWidth - alarmWidth) / 2;
      expect(rectOf(tester, "Störung melden").width, moreOrLessEquals(reportWidth + extra));
      expect(rectOf(tester, "Notruf").width, moreOrLessEquals(alarmWidth + extra));
    });

    testWidgets("stacks its buttons across the width once a label would wrap side by side", (tester) async {
      await pumpComponent(
        tester,
        SizedBox(
          width: 300,
          child: RuviaButtonRow(
            children: [
              RuviaButton.secondary(label: "Ja", onPressed: () {}),
              RuviaButton.primary(label: "Störung melden", onPressed: () {}),
            ],
          ),
        ),
      );

      final yes = rectOf(tester, "Ja");
      final report = rectOf(tester, "Störung melden");
      expect([yes.width, report.width, report.left - yes.left, report.top - yes.bottom], [300, 300, 0, 8]);
      expect(tester.getSize(find.byType(RuviaButtonRow)), const Size(300, 104));
    });

    testWidgets("keeps the buttons side by side down to the width their labels and the gap take", (tester) async {
      final report = RuviaButton.secondary(label: "Störung melden", icon: Icons.build_outlined, onPressed: () {});
      final alarm = RuviaButton.emergency(label: "Notruf", icon: Icons.warning_amber_rounded, onPressed: () {});
      final reportWidth = await widthAlone(tester, report);
      final alarmWidth = await widthAlone(tester, alarm);

      Future<void> pumpRow(double rowWidth) => pumpComponent(
        tester,
        SizedBox(
          width: rowWidth,
          child: RuviaButtonRow(children: [report, alarm]),
        ),
      );

      await pumpRow(reportWidth + alarmWidth + 8);
      expect(rectOf(tester, "Notruf").top, rectOf(tester, "Störung melden").top);
      expect(rectOf(tester, "Störung melden").width, moreOrLessEquals(reportWidth));

      await pumpRow(reportWidth + alarmWidth + 7);
      expect(rectOf(tester, "Notruf").top, greaterThan(rectOf(tester, "Störung melden").bottom));
    });

    testWidgets("keeps each button as wide as its label when rounding leaves a hair less room", (tester) async {
      final report = RuviaButton.secondary(label: "Störung melden", icon: Icons.build_outlined, onPressed: () {});
      final alarm = RuviaButton.emergency(label: "Notruf", icon: Icons.warning_amber_rounded, onPressed: () {});
      final reportWidth = await widthAlone(tester, report);
      final alarmWidth = await widthAlone(tester, alarm);

      await pumpComponent(
        tester,
        SizedBox(
          width: reportWidth + alarmWidth + 8 - 1e-11,
          child: RuviaButtonRow(children: [report, alarm]),
        ),
      );

      expect(rectOf(tester, "Notruf").top, rectOf(tester, "Störung melden").top);
      expect([rectOf(tester, "Störung melden").width, rectOf(tester, "Notruf").width], [reportWidth, alarmWidth]);
    });

    testWidgets("stacks buttons whose labels fit at the usual size once the text is large", (tester) async {
      Future<void> pumpRow() => pumpComponent(
        tester,
        SizedBox(
          width: 250,
          child: RuviaButtonRow(
            children: [
              RuviaButton.secondary(label: "Ja", onPressed: () {}),
              RuviaButton.primary(label: "Nein", onPressed: () {}),
            ],
          ),
        ),
      );

      await pumpRow();
      expect(rectOf(tester, "Nein").top, rectOf(tester, "Ja").top);

      tester.platformDispatcher.textScaleFactorTestValue = 2.5;
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      await pumpRow();
      expect(rectOf(tester, "Nein").top, greaterThan(rectOf(tester, "Ja").bottom));
    });

    testWidgets("gives a single button the whole width, and takes no room without buttons", (tester) async {
      await pumpComponent(
        tester,
        SizedBox(
          width: 300,
          child: RuviaButtonRow(
            children: [RuviaButton.primary(label: "Ja", onPressed: () {})],
          ),
        ),
      );
      expect(rectOf(tester, "Ja").width, 300);

      await pumpComponent(tester, const RuviaButtonRow(children: []));
      expect(tester.getSize(find.byType(RuviaButtonRow)), Size.zero);
      expect(renderOf(tester, find.byType(RuviaButtonRow)).getMaxIntrinsicWidth(double.infinity), 0);
    });

    testWidgets("is as high as its highest button side by side, and as high as it is told", (tester) async {
      Widget row() => RuviaButtonRow(
        children: [
          RuviaButton.primary(label: "Ja", onPressed: () {}),
          RuviaButton.primary(label: "Nein", onPressed: () {}, small: true),
        ],
      );

      await pumpComponent(tester, SizedBox(width: 400, child: row()));
      expect(tester.getSize(find.byType(RuviaButtonRow)), const Size(400, 48));

      await pumpComponent(tester, SizedBox(width: 400, height: 80, child: row()));
      expect(tester.getSize(find.byType(RuviaButtonRow)), const Size(400, 80));
    });

    testWidgets("keeps the gap it is given, and a new one once it changes", (tester) async {
      Future<void> pumpRow(double spacing) => pumpComponent(
        tester,
        SizedBox(
          width: 400,
          child: RuviaButtonRow(
            spacing: spacing,
            children: [
              RuviaButton.secondary(label: "Ja", onPressed: () {}),
              RuviaButton.primary(label: "Nein", onPressed: () {}),
            ],
          ),
        ),
      );

      await pumpRow(16);
      expect(rectOf(tester, "Nein").left - rectOf(tester, "Ja").right, 16);

      await pumpRow(24);
      expect(rectOf(tester, "Nein").left - rectOf(tester, "Ja").right, 24);
    });

    testWidgets("passes a tap to the button under it, side by side and stacked", (tester) async {
      final taps = <String>[];
      Future<void> pumpRow(double width) => pumpComponent(
        tester,
        SizedBox(
          width: width,
          child: RuviaButtonRow(
            children: [
              RuviaButton.secondary(label: "Ja", onPressed: () => taps.add("Ja")),
              RuviaButton.primary(label: "Störung melden", onPressed: () => taps.add("Störung melden")),
            ],
          ),
        ),
      );

      await pumpRow(600);
      await tester.tap(find.text("Störung melden"));
      await pumpRow(300);
      await tester.tap(find.text("Störung melden"));
      await tester.tap(find.text("Ja"));

      expect(taps, ["Störung melden", "Störung melden", "Ja"]);
    });

    testWidgets("hugs its labels side by side when nothing bounds its width", (tester) async {
      final yesWidth = await widthAlone(tester, RuviaButton.primary(label: "Ja", onPressed: () {}));
      final reportWidth = await widthAlone(tester, RuviaButton.secondary(label: "Störung melden", onPressed: () {}));

      await pumpComponent(
        tester,
        Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            RuviaButtonRow(
              children: [
                RuviaButton.primary(label: "Ja", onPressed: () {}),
                RuviaButton.secondary(label: "Störung melden", onPressed: () {}),
              ],
            ),
          ],
        ),
      );

      expect([rectOf(tester, "Ja").width, rectOf(tester, "Störung melden").width], [yesWidth, reportWidth]);
      expect(rectOf(tester, "Ja").top, rectOf(tester, "Störung melden").top);
      expect(tester.getSize(find.byType(RuviaButtonRow)).width, yesWidth + reportWidth + 8);
    });

    testWidgets("answers its intrinsic sizes: the widest button for its narrowest, side by side for its widest, the height it takes", (tester) async {
      await pumpComponent(
        tester,
        SizedBox(
          width: 300,
          child: RuviaButtonRow(
            children: [
              RuviaButton.secondary(label: "Ja", onPressed: () {}),
              RuviaButton.primary(label: "Störung melden", onPressed: () {}),
            ],
          ),
        ),
      );
      final row = renderOf(tester, find.byType(RuviaButtonRow));
      final yes = renderOf(tester, find.ancestor(of: find.text("Ja"), matching: find.byType(RuviaButton)));
      final report = renderOf(tester, find.ancestor(of: find.text("Störung melden"), matching: find.byType(RuviaButton)));

      expect(row.getMinIntrinsicWidth(double.infinity), report.getMinIntrinsicWidth(double.infinity));
      expect(row.getMaxIntrinsicWidth(double.infinity), yes.getMaxIntrinsicWidth(double.infinity) + report.getMaxIntrinsicWidth(double.infinity) + 8);
      expect([row.getMinIntrinsicHeight(300), row.getMaxIntrinsicHeight(300)], [104, 104]);
      expect([row.getMinIntrinsicHeight(double.infinity), row.getMaxIntrinsicHeight(double.infinity)], [48, 48]);
      expect(row.getDryLayout(const BoxConstraints(maxWidth: 300)), const Size(300, 104));
      expect(row.getDryLayout(const BoxConstraints(maxWidth: 1000)), const Size(1000, 48));
    });

    testWidgets("sizes itself in an IntrinsicHeight to the buttons stacked", (tester) async {
      await pumpComponent(
        tester,
        SizedBox(
          width: 300,
          child: IntrinsicHeight(
            child: RuviaButtonRow(
              children: [
                RuviaButton.secondary(label: "Ja", onPressed: () {}),
                RuviaButton.primary(label: "Störung melden", onPressed: () {}),
              ],
            ),
          ),
        ),
      );

      expect(tester.getSize(find.byType(RuviaButtonRow)), const Size(300, 104));
    });
  });

  group("accessibility", () {
    testWidgets("passes the accessibility checks in light and dark, and with text at 200 %", (tester) async {
      await expectAccessibleInEveryMode(
        tester,
        (theme) => pumpComponent(
          tester,
          SizedBox(
            width: 360,
            child: RuviaButtonRow(
              children: [
                RuviaButton.secondary(label: "Abbrechen", onPressed: () {}),
                RuviaButton.primary(label: "Speichern", onPressed: () {}),
              ],
            ),
          ),
          theme: theme,
        ),
      );
    });
  });
}
