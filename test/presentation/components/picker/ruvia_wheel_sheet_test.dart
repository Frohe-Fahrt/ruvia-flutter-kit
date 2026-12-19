import "package:flutter/cupertino.dart";
import "package:flutter/gestures.dart";
import "package:flutter/material.dart";
import "package:flutter/services.dart";
import "package:flutter_test/flutter_test.dart";
import "package:ruvia_kit/ruvia_kit.dart";
import "package:ruvia_kit/testing.dart";

import "../../../helpers/screen_test_harness.dart";

void main() {
  Future<List<Object?>> pumpOpener(WidgetTester tester, Future<Object?> Function(BuildContext) show, {ThemeData? theme}) async {
    final results = <Object?>[];
    await pumpComponent(
      tester,
      Builder(
        builder: (context) => TextButton(onPressed: () async => results.add(await show(context)), child: const Text("Öffnen")),
      ),
      theme: theme,
    );
    await tester.tap(find.text("Öffnen"));
    await tester.pumpAndSettle();
    return results;
  }

  CupertinoDatePicker wheel(WidgetTester tester) => tester.widget<CupertinoDatePicker>(find.byKey(const Key("ruviaWheel")));

  group("the sheet", () {
    testWidgets("turns dark with the app while it is open", (tester) async {
      Color sheetColor() => tester.widget<Material>(find.descendant(of: find.byType(BottomSheet), matching: find.byType(Material)).first).color!;
      await pumpOpener(tester, (context) => RuviaWheelSheet.showTime(context, title: "Beginn", initial: const TimeOfDay(hour: 8, minute: 0)));
      expect(sheetColor(), RuviaColors.light.surface);

      await pumpComponent(
        tester,
        TextButton(onPressed: () {}, child: const Text("Öffnen")),
        theme: darkThemeData,
      );
      await tester.pumpAndSettle();

      expect(find.byKey(const Key("ruviaWheel")), findsOneWidget);
      expect(sheetColor(), RuviaColors.dark.surface);
    });
  });

  group("showTime", () {
    testWidgets("returns the time the wheels were turned to once it is taken", (tester) async {
      final results = await pumpOpener(tester, (context) => RuviaWheelSheet.showTime(context, title: "Beginn", initial: const TimeOfDay(hour: 8, minute: 0)));

      wheel(tester).onDateTimeChanged(DateTime(2000, 1, 1, 17, 45));
      await tester.tap(find.byKey(const Key("ruviaWheelApply")));
      await tester.pumpAndSettle();

      expect(results, [const TimeOfDay(hour: 17, minute: 45)]);
    });

    testWidgets("returns the time it opened on when it is taken unturned", (tester) async {
      final results = await pumpOpener(tester, (context) => RuviaWheelSheet.showTime(context, title: "Beginn", initial: const TimeOfDay(hour: 8, minute: 0)));

      await tester.tap(find.text("Übernehmen"));
      await tester.pumpAndSettle();

      expect(results, [const TimeOfDay(hour: 8, minute: 0)]);
    });

    testWidgets("returns nothing when closed by its button, by Escape or beside it", (tester) async {
      final results = await pumpOpener(tester, (context) => RuviaWheelSheet.showTime(context, title: "Beginn", initial: const TimeOfDay(hour: 8, minute: 0)));
      await tester.tap(find.byTooltip("Schließen"));
      await tester.pumpAndSettle();

      await tester.tap(find.text("Öffnen"));
      await tester.pumpAndSettle();
      await tester.sendKeyEvent(LogicalKeyboardKey.escape);
      await tester.pumpAndSettle();

      await tester.tap(find.text("Öffnen"));
      await tester.pumpAndSettle();
      await tester.tapAt(const Offset(20, 20));
      await tester.pumpAndSettle();

      expect(results, [null, null, null]);
      expect(find.byType(RuviaWheelSheet), findsNothing);
    });

    testWidgets("marks its title as a heading", (tester) async {
      await pumpOpener(tester, (context) => RuviaWheelSheet.showTime(context, title: "Beginn", initial: const TimeOfDay(hour: 8, minute: 0)));

      expect(tester.getSemantics(find.text("Beginn")), isSemantics(isHeader: true, label: "Beginn"));
    });

    testWidgets("keeps to the width content keeps to", (tester) async {
      tester.view.physicalSize = const Size(1440, 900);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await pumpOpener(tester, (context) => RuviaWheelSheet.showTime(context, title: "Beginn", initial: const TimeOfDay(hour: 8, minute: 0)));

      expect(tester.getSize(find.byType(RuviaWheelSheet)).width, RuviaSize.contentMaxWidth);
    });

    testWidgets("draws the wheels in the dark theme's ink", (tester) async {
      await pumpOpener(
        tester,
        (context) => RuviaWheelSheet.showTime(context, title: "Beginn", initial: const TimeOfDay(hour: 8, minute: 0)),
        theme: darkThemeData,
      );

      final cupertinoTheme = CupertinoTheme.of(tester.element(find.byKey(const Key("ruviaWheel"))));
      expect(cupertinoTheme.brightness, Brightness.dark);
      expect(cupertinoTheme.textTheme.dateTimePickerTextStyle.color, RuviaColors.dark.ink);
    });
  });

  group("the sheet", () {
    testWidgets("covers the whole app, also from a page of a nested navigator", (tester) async {
      const nested = Key("nestedNavigator");
      await pumpComponent(
        tester,
        Navigator(
          key: nested,
          onGenerateRoute: (_) => MaterialPageRoute<void>(
            builder: (context) => TextButton(
              onPressed: () => RuviaWheelSheet.showTime(context, title: "Beginn", initial: const TimeOfDay(hour: 8, minute: 0)),
              child: const Text("Öffnen"),
            ),
          ),
        ),
      );

      await tester.tap(find.text("Öffnen"));
      await tester.pumpAndSettle();

      expect(find.byKey(const Key("ruviaWheel")), findsOneWidget);
      expect(find.descendant(of: find.byKey(nested), matching: find.byKey(const Key("ruviaWheel"))), findsNothing);
    });
  });

  group("the wheels", () {
    for (final kind in [PointerDeviceKind.mouse, PointerDeviceKind.touch, PointerDeviceKind.trackpad]) {
      testWidgets("turn when dragged by a ${kind.name}", (tester) async {
        final results = await pumpOpener(tester, (context) => RuviaWheelSheet.showTime(context, title: "Beginn", initial: const TimeOfDay(hour: 8, minute: 0)));

        await tester.drag(find.text("08"), const Offset(0, -150), kind: kind);
        await tester.pumpAndSettle();
        await tester.tap(find.byKey(const Key("ruviaWheelApply")));
        await tester.pumpAndSettle();

        expect((results.single! as TimeOfDay).hour, greaterThan(8));
      });
    }
  });

  group("showDate", () {
    testWidgets("returns the day without its time of day", (tester) async {
      final results = await pumpOpener(
        tester,
        (context) => RuviaWheelSheet.showDate(context, title: "Tag", initial: DateTime(2026, 12, 18), first: DateTime(2026), last: DateTime(2027, 12, 31)),
      );

      wheel(tester).onDateTimeChanged(DateTime(2027, 2, 3, 13, 14));
      await tester.tap(find.byKey(const Key("ruviaWheelApply")));
      await tester.pumpAndSettle();

      expect(results, [DateTime(2027, 2, 3)]);
    });

    testWidgets("opens on the last day it takes when the day given is later", (tester) async {
      await pumpOpener(
        tester,
        (context) => RuviaWheelSheet.showDate(context, title: "Tag", initial: DateTime(2028, 5, 5), first: DateTime(2026), last: DateTime(2027, 12, 31)),
      );

      expect(wheel(tester).initialDateTime, DateTime(2027, 12, 31));
    });
  });

  group("accessibility", () {
    testWidgets("passes the accessibility checks in light and dark, and with text at 200 %", (tester) async {
      await pumpOpener(tester, (context) => RuviaWheelSheet.showTime(context, title: "Beginn", initial: const TimeOfDay(hour: 8, minute: 0)));

      // The sheet stays open while the app under it changes its theme.
      await expectAccessibleInEveryMode(
        tester,
        (theme) => pumpComponent(
          tester,
          TextButton(onPressed: () {}, child: const Text("Öffnen")),
          theme: theme,
        ),
      );
      expect(find.byKey(const Key("ruviaWheel")), findsOneWidget);
    });
  });
}
