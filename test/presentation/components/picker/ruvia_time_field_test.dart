import "package:flutter/cupertino.dart";
import "package:flutter/gestures.dart";
import "package:flutter/material.dart";
import "package:flutter/rendering.dart";
import "package:flutter/services.dart";
import "package:flutter_test/flutter_test.dart";
import "package:ruvia_kit/ruvia_kit.dart";
import "package:ruvia_kit/testing.dart";

import "../../../helpers/screen_test_harness.dart";

void main() {
  late TextEditingController controller;
  late List<String> changes;

  setUp(() {
    controller = TextEditingController();
    changes = [];
  });

  tearDown(() => controller.dispose());

  Future<void> pumpField(
    WidgetTester tester, {
    String text = "",
    String? errorText,
    String? helperText,
    String? hintText,
    TimeOfDay? initialTime,
    bool typed = false,
    bool clearable = false,
    bool dense = false,
    bool enabled = true,
    double width = 240,
    ThemeData? theme,
  }) async {
    controller.text = text;
    await pumpComponent(
      tester,
      SizedBox(
        width: width,
        child: RuviaTimeField(
          key: const Key("startsAt"),
          label: "Beginn",
          controller: controller,
          errorText: errorText,
          helperText: helperText,
          hintText: hintText,
          initialTime: initialTime,
          typed: typed,
          clearable: clearable,
          dense: dense,
          enabled: enabled,
          onChanged: changes.add,
        ),
      ),
      theme: theme,
    );
  }

  CupertinoDatePicker wheel(WidgetTester tester) => tester.widget<CupertinoDatePicker>(find.byKey(const Key("ruviaWheel")));

  Future<void> open(WidgetTester tester) async {
    await tester.tap(find.byType(InputDecorator));
    await tester.pumpAndSettle();
  }

  group("RuviaTimeField", () {
    testWidgets("shows its label above and the time it holds", (tester) async {
      await pumpField(tester, text: "08:30");

      expect(find.text("Beginn"), findsOneWidget);
      expect(find.text("08:30"), findsOneWidget);
      expect(tester.getTopLeft(find.text("Beginn")).dy, lessThan(tester.getTopLeft(find.text("08:30")).dy));
    });

    testWidgets("shows the shape of a time while it is empty, in a muted colour", (tester) async {
      await pumpField(tester);

      expect(tester.widget<Text>(find.text("--:--")).style?.color, RuviaColors.light.inkMuted);
    });

    testWidgets("cannot be typed into", (tester) async {
      await pumpField(tester, text: "08:30");

      expect(find.byType(EditableText), findsNothing);
    });

    testWidgets("opens the wheels on the field's time, titled with its label, on the 24-hour clock", (tester) async {
      await pumpField(tester, text: "14:35");

      await open(tester);

      expect(find.byType(RuviaWheelSheet), findsOneWidget);
      expect(find.descendant(of: find.byType(RuviaWheelSheet), matching: find.text("Beginn")), findsOneWidget);
      expect(wheel(tester).mode, CupertinoDatePickerMode.time);
      expect(wheel(tester).use24hFormat, isTrue);
      expect(TimeOfDay.fromDateTime(wheel(tester).initialDateTime), const TimeOfDay(hour: 14, minute: 35));
      expect(wheel(tester).minuteInterval, 5);
    });

    testWidgets("turns the minutes one by one when the field's time lies between two steps", (tester) async {
      await pumpField(tester, text: "8:03");

      await open(tester);

      expect(wheel(tester).minuteInterval, 1);
      expect(TimeOfDay.fromDateTime(wheel(tester).initialDateTime), const TimeOfDay(hour: 8, minute: 3));
    });

    testWidgets("opens an empty field on the time it is given", (tester) async {
      await pumpField(tester, initialTime: const TimeOfDay(hour: 6, minute: 0));

      await open(tester);

      expect(TimeOfDay.fromDateTime(wheel(tester).initialDateTime), const TimeOfDay(hour: 6, minute: 0));
    });

    testWidgets("opens an empty field without a time on the current time, on a step of the minutes", (tester) async {
      await pumpField(tester);

      await open(tester);

      final now = TimeOfDay.now();
      final start = TimeOfDay.fromDateTime(wheel(tester).initialDateTime);
      expect(start.minute % 5, 0);
      expect(start.hour * 60 + start.minute, inInclusiveRange(now.hour * 60 + now.minute - 5, now.hour * 60 + now.minute));
    });

    testWidgets("writes the time taken as HH:MM and passes it on once", (tester) async {
      await pumpField(tester, text: "14:35");

      await pickRuviaTime(tester, find.byKey(const Key("startsAt")), 7, 5);

      expect(controller.text, "07:05");
      expect(find.text("07:05"), findsOneWidget);
      expect(changes, ["07:05"]);
      expect(find.byType(RuviaWheelSheet), findsNothing);
    });

    testWidgets("passes nothing on when the time taken is the one it holds", (tester) async {
      await pumpField(tester, text: "14:35");

      await pickRuviaTime(tester, find.byKey(const Key("startsAt")), 14, 35);

      expect(controller.text, "14:35");
      expect(changes, isEmpty);
    });

    testWidgets("changes nothing when the sheet is closed without taking", (tester) async {
      await pumpField(tester, text: "14:35");
      await open(tester);

      wheel(tester).onDateTimeChanged(DateTime(2000, 1, 1, 9, 0));
      await tester.tap(find.byKey(const Key("ruviaWheelClose")));
      await tester.pumpAndSettle();

      expect(find.byType(RuviaWheelSheet), findsNothing);
      expect(controller.text, "14:35");
      expect(changes, isEmpty);
    });

    testWidgets("shows a time the controller gets from elsewhere", (tester) async {
      await pumpField(tester);

      controller.text = "22:15";
      await tester.pump();

      expect(find.text("22:15"), findsOneWidget);
    });

    testWidgets("opens on Enter once the keyboard has moved the focus to it", (tester) async {
      await pumpField(tester, text: "14:35");

      await tester.sendKeyEvent(LogicalKeyboardKey.tab);
      await tester.pump();
      await tester.sendKeyEvent(LogicalKeyboardKey.enter);
      await tester.pumpAndSettle();

      expect(find.byType(RuviaWheelSheet), findsOneWidget);
    });

    testWidgets("is a button that a screen reader reads with its label and time", (tester) async {
      await pumpField(tester, text: "14:35");

      expect(
        tester.getSemantics(find.byType(InkWell).first),
        isSemantics(isButton: true, isEnabled: true, hasEnabledState: true, label: "Beginn", value: "14:35", hasTapAction: true, isFocusable: true),
      );
    });

    testWidgets("tells a screen reader what to do while it is empty", (tester) async {
      await pumpField(tester);

      expect(tester.getSemantics(find.byType(InkWell).first), isSemantics(isButton: true, label: "Beginn", hint: "Uhrzeit wählen", hasTapAction: true));
    });

    testWidgets("shows an error below, in error-text, with a red border", (tester) async {
      await pumpField(tester, text: "14:35", errorText: "Bitte eine Uhrzeit wählen.", helperText: "Hilfe");

      expect(tester.widget<Text>(find.text("Bitte eine Uhrzeit wählen.")).style?.color, RuviaColors.light.errorText);
      expect(find.text("Hilfe"), findsNothing);
      expect(tester.widget<InputDecorator>(find.byType(InputDecorator)).decoration.error, isNotNull);
    });

    testWidgets("shows its help below while there is no error", (tester) async {
      await pumpField(tester, helperText: "Hilfe");

      expect(tester.widget<Text>(find.text("Hilfe")).style?.color, RuviaColors.light.inkMuted);
      expect(tester.widget<InputDecorator>(find.byType(InputDecorator)).decoration.error, isNull);
    });

    testWidgets("empties a field that may be empty by its button, and passes that on", (tester) async {
      await pumpField(tester, text: "14:35", clearable: true);

      await clearRuviaField(tester, find.byKey(const Key("startsAt")));

      expect(controller.text, "");
      expect(changes, [""]);
      expect(find.text("--:--"), findsOneWidget);
      expect(find.byKey(const Key("ruviaPickerClear")), findsNothing);
    });

    testWidgets("names the field on its button that empties it", (tester) async {
      await pumpField(tester, text: "14:35", clearable: true);

      expect(find.byTooltip("Beginn leeren"), findsOneWidget);
    });

    testWidgets("has no button to empty a field that must be filled", (tester) async {
      await pumpField(tester, text: "14:35");

      expect(find.byKey(const Key("ruviaPickerClear")), findsNothing);
    });

    testWidgets("leaves out the label and the line below when dense, and is as high as a small control", (tester) async {
      await pumpField(tester, text: "14:35", dense: true, errorText: "Falsch");

      expect(find.text("Beginn"), findsNothing);
      expect(find.text("Falsch"), findsNothing);
      expect(tester.getSize(find.byType(InputDecorator)).height, RuviaSize.controlSmall);
      expect(tester.widget<InputDecorator>(find.byType(InputDecorator)).decoration.error, isNotNull);
      expect(tester.getSemantics(find.byType(InkWell).first), isSemantics(isButton: true, label: "Beginn", value: "14:35"));
    });

    testWidgets("is as high as a control when not dense", (tester) async {
      await pumpField(tester, text: "14:35");

      expect(tester.getSize(find.byType(InputDecorator)).height, RuviaSize.control);
    });

    // The icon takes 28 of the text's room beside an outline, 24 in a dense box.
    for (final (dense, clearable, iconCost) in [(false, false, 28.0), (false, true, 28.0), (true, false, 24.0), (true, true, 24.0)]) {
      testWidgets("shows its icon while the time fits beside it, and the time alone in a box too narrow for both (dense: $dense, clearable: $clearable)", (
        tester,
      ) async {
        var iconShown = 0;
        var iconHidden = 0;
        for (var width = 60.0; width <= 220; width += 4) {
          await pumpField(tester, text: "18:00", dense: dense, clearable: clearable, width: width);
          final time = tester.renderObject<RenderParagraph>(find.text("18:00"));
          final needed = time.getMaxIntrinsicWidth(double.infinity);

          if (find.byIcon(Icons.schedule).evaluate().isNotEmpty) {
            iconShown++;
            expect(time.didExceedMaxLines, isFalse, reason: "width $width");
          } else {
            iconHidden++;
            expect(time.size.width - iconCost, lessThan(needed), reason: "width $width");
          }
        }

        expect(iconShown, greaterThan(0));
        expect(iconHidden, greaterThan(0));
      });
    }

    testWidgets("opens nothing while disabled", (tester) async {
      await pumpField(tester, text: "14:35", enabled: false, clearable: true);

      await tester.tap(find.byType(InputDecorator));
      await tester.pumpAndSettle();

      expect(find.byType(RuviaWheelSheet), findsNothing);
      expect(find.byKey(const Key("ruviaPickerClear")), findsNothing);
    });
  });

  group("RuviaTimeField, typed", () {
    Finder input() => find.byType(EditableText);

    Future<void> type(WidgetTester tester, String text) async {
      await tester.enterText(input(), text);
      await tester.pump();
    }

    Future<void> leave(WidgetTester tester) async {
      FocusManager.instance.primaryFocus?.unfocus();
      await tester.pump();
    }

    testWidgets("shows its label above a field to type into, and the shape of a time while it is empty", (tester) async {
      await pumpField(tester, typed: true);

      expect(find.text("Beginn"), findsOneWidget);
      expect(input(), findsOneWidget);
      expect(find.text("--:--"), findsOneWidget);
      expect(find.byIcon(Icons.schedule), findsOneWidget);
      expect(tester.getTopLeft(find.text("Beginn")).dy, lessThan(tester.getTopLeft(input()).dy));
    });

    testWidgets("opens no wheels when clicked", (tester) async {
      await pumpField(tester, text: "14:35", typed: true);

      await tester.tap(input());
      await tester.pumpAndSettle();

      expect(find.byType(RuviaWheelSheet), findsNothing);
    });

    testWidgets("passes the time on as HH:MM as soon as what is typed names one", (tester) async {
      await pumpField(tester, typed: true);

      await type(tester, "1430");

      expect(changes.last, "14:30");
      expect(controller.text, "1430");
    });

    testWidgets("passes on what is typed while it names no time", (tester) async {
      await pumpField(tester, typed: true);

      await type(tester, "25");

      expect(changes, ["25"]);
    });

    testWidgets("writes the time typed as HH:MM when the field loses the focus", (tester) async {
      await pumpField(tester, typed: true);

      await type(tester, "9");
      await leave(tester);

      expect(controller.text, "09:00");
      expect(find.text("09:00"), findsOneWidget);
      expect(changes, ["09:00"]);
    });

    testWidgets("writes the time typed as HH:MM on Enter", (tester) async {
      await pumpField(tester, typed: true);

      await type(tester, "9.30");
      await tester.testTextInput.receiveAction(TextInputAction.done);
      await tester.pump();

      expect(controller.text, "09:30");
    });

    testWidgets("has written the time as HH:MM before a button clicked beside it reads the field", (tester) async {
      final read = <String>[];
      await pumpComponent(
        tester,
        Column(
          children: [
            SizedBox(
              width: 240,
              child: RuviaTimeField(key: const Key("startsAt"), label: "Beginn", controller: controller, typed: true),
            ),
            TextButton(onPressed: () => read.add(controller.text), child: const Text("Speichern")),
          ],
        ),
      );

      await tester.enterText(input(), "930");
      await tester.tap(find.text("Speichern"), kind: PointerDeviceKind.mouse);
      await tester.pump();

      expect(read, ["09:30"]);
    }, variant: const TargetPlatformVariant({TargetPlatform.macOS, TargetPlatform.windows}));

    testWidgets("keeps what is typed when it names no time and the field loses the focus", (tester) async {
      await pumpField(tester, typed: true);

      await type(tester, "25:00");
      await leave(tester);

      expect(controller.text, "25:00");
    });

    testWidgets("takes digits, a colon and a point only, five at most", (tester) async {
      await pumpField(tester, typed: true);

      await type(tester, "a1b4:3c05");

      expect(controller.text, "14:30");
    });

    testWidgets("shows a time the controller gets from elsewhere", (tester) async {
      await pumpField(tester, typed: true);

      controller.text = "22:15";
      await tester.pump();

      expect(find.text("22:15"), findsOneWidget);
    });

    testWidgets("tells a screen reader how a time is typed while it is empty, and not the dashes", (tester) async {
      await pumpField(tester, typed: true);

      final semantics = tester.getSemantics(input());
      expect(semantics, isSemantics(isTextField: true, label: "Beginn", hint: "Uhrzeit eingeben, z. B. 14:30"));
      expect(semantics.label, isNot(contains("--:--")));
    });

    testWidgets("is read by a screen reader as a text field with its label", (tester) async {
      await pumpField(tester, text: "14:35", typed: true);

      expect(
        tester.getSemantics(input()),
        isSemantics(isTextField: true, label: "Beginn", value: "14:35", hasTapAction: true, isFocusable: true, hasEnabledState: true, isEnabled: true),
      );
    });

    testWidgets("shows an error below, in error-text, with a red border", (tester) async {
      await pumpField(tester, text: "25", typed: true, errorText: "Bitte eine Uhrzeit eingeben.", helperText: "Hilfe");

      expect(tester.widget<Text>(find.text("Bitte eine Uhrzeit eingeben.")).style?.color, RuviaColors.light.errorText);
      expect(find.text("Hilfe"), findsNothing);
      expect(tester.widget<TextField>(find.byType(TextField)).decoration?.error, isNotNull);
    });

    testWidgets("shows its help below while there is no error", (tester) async {
      await pumpField(tester, typed: true, helperText: "Hilfe");

      expect(tester.widget<Text>(find.text("Hilfe")).style?.color, RuviaColors.light.inkMuted);
      expect(tester.widget<TextField>(find.byType(TextField)).decoration?.error, isNull);
    });

    testWidgets("empties a field that may be empty by its button, and passes that on", (tester) async {
      await pumpField(tester, text: "14:35", typed: true, clearable: true);

      expect(find.byTooltip("Beginn leeren"), findsOneWidget);
      await clearRuviaField(tester, find.byKey(const Key("startsAt")));

      expect(controller.text, "");
      expect(changes, [""]);
      expect(find.byKey(const Key("ruviaPickerClear")), findsNothing);
    });

    testWidgets("has no button to empty a field that must be filled", (tester) async {
      await pumpField(tester, text: "14:35", typed: true);

      expect(find.byKey(const Key("ruviaPickerClear")), findsNothing);
    });

    testWidgets("leaves out the label and the line below when dense, and is as high as a small control", (tester) async {
      await pumpField(tester, text: "14:35", typed: true, dense: true, errorText: "Falsch");

      expect(find.text("Beginn"), findsNothing);
      expect(find.text("Falsch"), findsNothing);
      expect(tester.getSize(find.byType(TextField)).height, RuviaSize.controlSmall);
      expect(tester.widget<TextField>(find.byType(TextField)).decoration?.error, isNotNull);
      expect(tester.getSemantics(input()), isSemantics(isTextField: true, label: "Beginn", value: "14:35"));
    });

    testWidgets("is as high as a control when not dense", (tester) async {
      await pumpField(tester, text: "14:35", typed: true);

      expect(tester.getSize(find.byType(TextField)).height, RuviaSize.control);
    });

    // The clock takes 28 of the text's room beside an outline, 24 in a dense box; the
    // cursor keeps 3 beside the text.
    for (final (dense, iconCost) in [(false, 28.0), (true, 24.0)]) {
      testWidgets("shows its clock while a time and the cursor fit beside it, and none in a box too narrow for both (dense: $dense)", (tester) async {
        var iconShown = 0;
        var iconHidden = 0;
        for (var width = 60.0; width <= 220; width += 4) {
          await pumpField(tester, text: "18:00", typed: true, dense: dense, width: width);
          final iconShownWithText = find.byIcon(Icons.schedule).evaluate().isNotEmpty;
          // The clock stays when the field is emptied, and the hint then fits beside it.
          controller.clear();
          await tester.pump();
          final hintShown = find.byIcon(Icons.schedule).evaluate().isNotEmpty;
          expect(hintShown, iconShownWithText, reason: "width $width");
          if (hintShown) {
            final hintRoom = tester.getSize(find.byType(EditableText)).width;
            final hint = TextPainter(
              text: TextSpan(text: "--:--", style: tester.widget<Text>(find.text("--:--")).style),
              textDirection: TextDirection.ltr,
            )..layout();
            expect(hintRoom, greaterThanOrEqualTo(hint.width), reason: "hint, width $width");
            hint.dispose();
          }
          controller.text = "18:00";
          await tester.pump();
          final room = tester.getSize(find.byType(EditableText)).width;
          final painter = TextPainter(
            text: TextSpan(text: "18:00", style: tester.widget<EditableText>(find.byType(EditableText)).style),
            textDirection: TextDirection.ltr,
          )..layout();
          final needed = painter.width + 3;
          painter.dispose();

          if (find.byIcon(Icons.schedule).evaluate().isNotEmpty) {
            iconShown++;
            expect(room, greaterThanOrEqualTo(needed), reason: "width $width");
          } else {
            iconHidden++;
            expect(room - iconCost, lessThan(needed), reason: "width $width");
          }
        }

        expect(iconShown, greaterThan(0));
        expect(iconHidden, greaterThan(0));
      });
    }

    testWidgets("shows no clock where a hint of its own would not fit beside it, though a time would", (tester) async {
      // Ten characters of the test font are 160 wide: beside the clock in a box 220 wide,
      // a time has room and this hint has none.
      await pumpField(tester, typed: true, hintText: "--:-- Uhr.", width: 220);

      expect(find.byIcon(Icons.schedule), findsNothing);
      expect(tester.renderObject<RenderParagraph>(find.text("--:-- Uhr.")).didExceedMaxLines, isFalse);

      await pumpField(tester, typed: true, hintText: "--:--", width: 220);

      expect(find.byIcon(Icons.schedule), findsOneWidget);
    });

    testWidgets("takes nothing typed while disabled", (tester) async {
      await pumpField(tester, text: "14:35", typed: true, enabled: false, clearable: true);

      expect(tester.widget<TextField>(find.byType(TextField)).enabled, isFalse);
      expect(find.byKey(const Key("ruviaPickerClear")), findsNothing);
    });

    testWidgets("is set by pickRuviaTime, which types the time", (tester) async {
      await pumpField(tester, typed: true);

      await pickRuviaTime(tester, find.byKey(const Key("startsAt")), 7, 5);

      expect(controller.text, "07:05");
      expect(changes.last, "07:05");
      expect(find.byType(RuviaWheelSheet), findsNothing);
    });
  });

  group("parse", () {
    test("reads H:MM and HH:MM, with spaces around", () {
      expect(RuviaTimeField.parse("5:30"), const TimeOfDay(hour: 5, minute: 30));
      expect(RuviaTimeField.parse(" 23:59 "), const TimeOfDay(hour: 23, minute: 59));
    });

    test("reads a point in place of the colon", () {
      expect(RuviaTimeField.parse("9.30"), const TimeOfDay(hour: 9, minute: 30));
      expect(RuviaTimeField.parse("14.05"), const TimeOfDay(hour: 14, minute: 5));
    });

    test("reads digits alone: an hour, or the hour followed by the minutes", () {
      expect(RuviaTimeField.parse("9"), const TimeOfDay(hour: 9, minute: 0));
      expect(RuviaTimeField.parse("14"), const TimeOfDay(hour: 14, minute: 0));
      expect(RuviaTimeField.parse("930"), const TimeOfDay(hour: 9, minute: 30));
      expect(RuviaTimeField.parse("1430"), const TimeOfDay(hour: 14, minute: 30));
      expect(RuviaTimeField.parse("0005"), const TimeOfDay(hour: 0, minute: 5));
    });

    test("reads no time that is none", () {
      expect(RuviaTimeField.parse(""), isNull);
      expect(RuviaTimeField.parse("24:00"), isNull);
      expect(RuviaTimeField.parse("12:60"), isNull);
      expect(RuviaTimeField.parse("24"), isNull);
      expect(RuviaTimeField.parse("2400"), isNull);
      expect(RuviaTimeField.parse("1260"), isNull);
      expect(RuviaTimeField.parse("14305"), isNull);
      expect(RuviaTimeField.parse("14:3"), isNull);
      expect(RuviaTimeField.parse("14-30"), isNull);
      expect(RuviaTimeField.parse("14 Uhr"), isNull);
    });
  });

  group("format", () {
    test("writes two digits each", () {
      expect(RuviaTimeField.format(const TimeOfDay(hour: 7, minute: 5)), "07:05");
      expect(RuviaTimeField.format(const TimeOfDay(hour: 23, minute: 45)), "23:45");
    });
  });

  group("accessibility", () {
    testWidgets("passes the accessibility checks in light and dark, and with text at 200 %", (tester) async {
      await expectAccessibleInEveryMode(
        tester,
        (theme) => pumpLocalizedScreen(
          tester,
          Scaffold(
            body: SizedBox(
              width: 320,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  RuviaTimeField(label: "Abfahrt", controller: controller, clearable: true, helperText: "Frühestens"),
                  RuviaTimeField(label: "Ankunft", controller: TextEditingController(), typed: true, errorText: "Bitte eine Zeit eingeben"),
                  RuviaTimeField(label: "Beginn", controller: TextEditingController(), dense: true, enabled: false),
                ],
              ),
            ),
          ),
          theme: theme,
        ),
      );
    });
  });
}
