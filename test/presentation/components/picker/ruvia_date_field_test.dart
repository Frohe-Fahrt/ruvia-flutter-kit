import "package:flutter/cupertino.dart";
import "package:flutter/material.dart";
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
    DateTime? initialDate,
    DateTime? firstDate,
    DateTime? lastDate,
    bool clearable = false,
    Locale locale = const Locale("de"),
  }) async {
    controller.text = text;
    await pumpLocalizedScreen(
      tester,
      Scaffold(
        body: Center(
          child: SizedBox(
            width: 280,
            child: RuviaDateField(
              key: const Key("day"),
              label: "Tag",
              controller: controller,
              initialDate: initialDate,
              firstDate: firstDate,
              lastDate: lastDate,
              clearable: clearable,
              onChanged: changes.add,
            ),
          ),
        ),
      ),
      locale: locale,
    );
  }

  CupertinoDatePicker wheel(WidgetTester tester) => tester.widget<CupertinoDatePicker>(find.byKey(const Key("ruviaWheel")));

  Future<void> open(WidgetTester tester) async {
    await tester.tap(find.byType(InputDecorator));
    await tester.pumpAndSettle();
  }

  group("RuviaDateField", () {
    testWidgets("shows the language's shape of a date while it is empty, and tells a screen reader what to do", (tester) async {
      await pumpField(tester);

      expect(find.text("tt.mm.jjjj"), findsOneWidget);
      expect(tester.getSemantics(find.byType(InkWell).first), isSemantics(isButton: true, label: "Tag", hint: "Tag wählen", hasTapAction: true));

      await pumpField(tester, locale: const Locale("en"));

      expect(find.text("mm/dd/yyyy"), findsOneWidget);
    });

    testWidgets("opens the wheels for a day on the field's day, with its weekday and the language's order", (tester) async {
      await pumpField(tester, text: "18.12.2026");

      await open(tester);

      expect(wheel(tester).mode, CupertinoDatePickerMode.date);
      expect(wheel(tester).showDayOfWeek, isTrue);
      expect(wheel(tester).initialDateTime, DateTime(2026, 12, 18));
      expect(find.text("Dezember"), findsWidgets);
    });

    testWidgets("keeps the wheels within the first and the last day it takes", (tester) async {
      await pumpField(tester, text: "18.12.2026", firstDate: DateTime(2026, 12, 20, 9, 30), lastDate: DateTime(2027, 1, 31));

      await open(tester);

      expect(wheel(tester).initialDateTime, DateTime(2026, 12, 20));
      expect(wheel(tester).minimumDate, DateTime(2026, 12, 20));
      expect(wheel(tester).maximumDate, DateTime(2027, 1, 31));
    });

    testWidgets("opens an empty field on the day it is given", (tester) async {
      await pumpField(tester, initialDate: DateTime(2027, 3, 1));

      await open(tester);

      expect(wheel(tester).initialDateTime, DateTime(2027, 3, 1));
    });

    testWidgets("opens an empty field without a day on today", (tester) async {
      await pumpField(tester);

      await open(tester);

      expect(wheel(tester).initialDateTime, DateUtils.dateOnly(DateTime.now()));
    });

    testWidgets("writes the day taken as the language writes dates and passes it on", (tester) async {
      await pumpField(tester, text: "18.12.2026");

      await pickRuviaDate(tester, find.byKey(const Key("day")), DateTime(2027, 1, 4));

      expect(controller.text, "4.1.2027");
      expect(changes, ["4.1.2027"]);
    });

    testWidgets("passes nothing on when the day taken is the one it holds", (tester) async {
      await pumpField(tester, text: "18.12.2026");

      await pickRuviaDate(tester, find.byKey(const Key("day")), DateTime(2026, 12, 18));

      expect(controller.text, "18.12.2026");
      expect(changes, isEmpty);
    });

    testWidgets("changes nothing when the sheet is closed without taking", (tester) async {
      await pumpField(tester, text: "18.12.2026");
      await open(tester);

      await tester.tap(find.byKey(const Key("ruviaWheelClose")));
      await tester.pumpAndSettle();

      expect(controller.text, "18.12.2026");
      expect(changes, isEmpty);
    });

    testWidgets("writes the day in English as English writes dates", (tester) async {
      await pumpField(tester, locale: const Locale("en"));

      await pickRuviaDate(tester, find.byKey(const Key("day")), DateTime(2027, 1, 4));

      expect(controller.text, "1/4/2027");
    });

    testWidgets("empties a field that may be empty by its button", (tester) async {
      await pumpField(tester, text: "18.12.2026", clearable: true);

      await clearRuviaField(tester, find.byKey(const Key("day")));

      expect(controller.text, "");
      expect(changes, [""]);
    });
  });

  group("parse", () {
    testWidgets("reads the language's dates from the first to the last day", (tester) async {
      await pumpField(tester);
      final context = tester.element(find.byType(RuviaDateField));

      expect(RuviaDateField.parse(context, "1.1.2027"), DateTime(2027));
      expect(RuviaDateField.parse(context, " 31.12.2100 "), DateTime(2100, 12, 31));
      expect(RuviaDateField.parse(context, "31.12.1999"), isNull);
      expect(RuviaDateField.parse(context, "1.1.27"), isNull);
      expect(RuviaDateField.parse(context, "32.1.2027"), isNull);
    });

    testWidgets("reads what format writes", (tester) async {
      await pumpField(tester);
      final context = tester.element(find.byType(RuviaDateField));

      expect(RuviaDateField.format(context, DateTime(2027, 1, 4)), "4.1.2027");
      expect(RuviaDateField.parse(context, RuviaDateField.format(context, DateTime(2027, 1, 4))), DateTime(2027, 1, 4));
    });
  });
}
