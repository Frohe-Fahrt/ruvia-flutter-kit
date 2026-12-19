import "package:flutter/cupertino.dart";
import "package:flutter/material.dart";
import "package:flutter/rendering.dart";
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
    bool calendar = false,
    bool quickDays = false,
    bool clearable = false,
    bool dense = false,
    bool enabled = true,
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
              calendar: calendar,
              quickDays: quickDays,
              clearable: clearable,
              dense: dense,
              enabled: enabled,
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

  group("RuviaDateField, in the calendar", () {
    Finder calendarDialog() => find.byType(DatePickerDialog);

    testWidgets("opens Material's calendar dialog on the field's day, titled with its label, and no wheels", (tester) async {
      await pumpField(tester, text: "18.12.2026", calendar: true);

      await open(tester);

      expect(calendarDialog(), findsOneWidget);
      expect(find.byType(RuviaWheelSheet), findsNothing);
      final dialog = tester.widget<DatePickerDialog>(calendarDialog());
      expect(dialog.initialDate, DateTime(2026, 12, 18));
      expect(dialog.helpText, "Tag");
    });

    testWidgets("keeps the calendar within the first and the last day, and opens on the nearest of them", (tester) async {
      await pumpField(tester, text: "18.12.2026", calendar: true, firstDate: DateTime(2027, 1, 5, 9), lastDate: DateTime(2027, 3, 1));

      await open(tester);

      final dialog = tester.widget<DatePickerDialog>(calendarDialog());
      expect(dialog.firstDate, DateTime(2027, 1, 5));
      expect(dialog.lastDate, DateTime(2027, 3, 1));
      expect(dialog.initialDate, DateTime(2027, 1, 5));
    });

    testWidgets("opens on the last day when the field's day is later", (tester) async {
      await pumpField(tester, text: "18.12.2028", calendar: true, firstDate: DateTime(2027, 1, 5), lastDate: DateTime(2027, 3, 1));

      await open(tester);

      expect(tester.widget<DatePickerDialog>(calendarDialog()).initialDate, DateTime(2027, 3, 1));
    });

    testWidgets("opens an empty field on the day it is given", (tester) async {
      await pumpField(tester, calendar: true, initialDate: DateTime(2026, 12, 24));

      await open(tester);

      expect(tester.widget<DatePickerDialog>(calendarDialog()).initialDate, DateTime(2026, 12, 24));
    });

    testWidgets("writes the day clicked and taken with OK, and passes it on", (tester) async {
      await pumpField(tester, text: "18.12.2026", calendar: true);
      await open(tester);

      await tester.tap(find.descendant(of: calendarDialog(), matching: find.text("23")));
      await tester.pump();
      await tester.tap(find.text("OK"));
      await tester.pumpAndSettle();

      expect(controller.text, "23.12.2026");
      expect(changes, ["23.12.2026"]);
      expect(calendarDialog(), findsNothing);
    });

    testWidgets("changes nothing when the calendar is cancelled", (tester) async {
      await pumpField(tester, text: "18.12.2026", calendar: true);
      await open(tester);

      await tester.tap(find.descendant(of: calendarDialog(), matching: find.text("23")));
      await tester.tap(find.text("Abbrechen"));
      await tester.pumpAndSettle();

      expect(controller.text, "18.12.2026");
      expect(changes, isEmpty);
    });

    testWidgets("is set by pickRuviaDate, which types the day into the calendar", (tester) async {
      await pumpField(tester, text: "18.12.2026", calendar: true);

      await pickRuviaDate(tester, find.byKey(const Key("day")), DateTime(2027, 2, 3));

      expect(controller.text, "3.2.2027");
      expect(changes, ["3.2.2027"]);
    });
  });

  group("RuviaDateField, with quick days", () {
    DateTime today() => DateUtils.dateOnly(DateTime.now());

    Finder quickDay(String key) => find.byKey(Key(key));

    testWidgets("offers today, tomorrow and the day after below the field, each with its day", (tester) async {
      await pumpField(tester, quickDays: true);

      final tomorrow = DateUtils.addDaysToDate(today(), 1);
      expect(find.descendant(of: quickDay("ruviaQuickDayToday"), matching: find.text("Heute")), findsOneWidget);
      expect(find.descendant(of: quickDay("ruviaQuickDayTomorrow"), matching: find.text("Morgen")), findsOneWidget);
      expect(find.descendant(of: quickDay("ruviaQuickDayAfterTomorrow"), matching: find.text("Übermorgen")), findsOneWidget);
      expect(
        find.descendant(
          of: quickDay("ruviaQuickDayTomorrow"),
          matching: find.text(
            "${tomorrow.day}. ${const ["Jan.", "Feb.", "März", "Apr.", "Mai", "Juni", "Juli", "Aug.", "Sept.", "Okt.", "Nov.", "Dez."][tomorrow.month - 1]}",
          ),
        ),
        findsOneWidget,
      );
      expect(tester.getTopLeft(quickDay("ruviaQuickDayToday")).dy, greaterThan(tester.getBottomLeft(find.byType(InputDecorator)).dy));
    });

    testWidgets("writes the day of the one clicked and passes it on", (tester) async {
      await pumpField(tester, quickDays: true);
      final dayAfter = DateUtils.addDaysToDate(today(), 2);

      await tester.tap(quickDay("ruviaQuickDayAfterTomorrow"));
      await tester.pump();

      final written = "${dayAfter.day}.${dayAfter.month}.${dayAfter.year}";
      expect(controller.text, written);
      expect(changes, [written]);
    });

    testWidgets("marks the one whose day the field holds", (tester) async {
      await pumpField(tester, quickDays: true);

      await tester.tap(quickDay("ruviaQuickDayTomorrow"));
      await tester.pump();

      expect(
        tester.getSemantics(quickDay("ruviaQuickDayTomorrow")),
        isSemantics(isButton: true, isSelected: true, hasSelectedState: true, isEnabled: true, hasEnabledState: true, hasTapAction: true),
      );
      expect(
        tester.getSemantics(quickDay("ruviaQuickDayToday")),
        isSemantics(isButton: true, isSelected: false, hasSelectedState: true, isEnabled: true, hasEnabledState: true, hasTapAction: true),
      );
    });

    testWidgets("cannot take a day before the first or after the last", (tester) async {
      final tomorrow = DateUtils.addDaysToDate(today(), 1);
      await pumpField(tester, quickDays: true, firstDate: tomorrow, lastDate: tomorrow);

      await tester.tap(quickDay("ruviaQuickDayToday"));
      await tester.tap(quickDay("ruviaQuickDayAfterTomorrow"));
      await tester.pump();

      expect(controller.text, "");
      expect(changes, isEmpty);
      expect(tester.getSemantics(quickDay("ruviaQuickDayToday")), isSemantics(isButton: true, hasEnabledState: true, isEnabled: false, hasSelectedState: true));
      expect(
        tester.getSemantics(quickDay("ruviaQuickDayTomorrow")),
        isSemantics(isButton: true, hasEnabledState: true, isEnabled: true, hasSelectedState: true, hasTapAction: true),
      );
    });

    testWidgets("takes no day while the field is disabled", (tester) async {
      await pumpField(tester, quickDays: true, enabled: false);

      await tester.tap(quickDay("ruviaQuickDayToday"));
      await tester.pump();

      expect(controller.text, "");
    });

    testWidgets("shows none without quick days or in a dense field", (tester) async {
      await pumpField(tester);
      expect(quickDay("ruviaQuickDayToday"), findsNothing);

      await pumpField(tester, quickDays: true, dense: true);
      expect(quickDay("ruviaQuickDayToday"), findsNothing);
    });

    testWidgets("stand on their own below another field, and write the day as the field does", (tester) async {
      await pumpLocalizedScreen(
        tester,
        Scaffold(
          body: SizedBox(
            width: 400,
            child: RuviaQuickDays(controller: controller, onChanged: changes.add),
          ),
        ),
      );
      final tomorrow = DateUtils.addDaysToDate(today(), 1);

      await tester.tap(quickDay("ruviaQuickDayTomorrow"));
      await tester.pump();

      expect(RuviaDateField.parse(tester.element(quickDay("ruviaQuickDayTomorrow")), controller.text), tomorrow);
      expect(changes, [controller.text]);
      expect(
        tester.getSemantics(quickDay("ruviaQuickDayTomorrow")),
        isSemantics(isButton: true, isSelected: true, hasSelectedState: true, isEnabled: true, hasEnabledState: true, hasTapAction: true),
      );
    });

    testWidgets("shrinks a name too wide for its button rather than cut it short", (tester) async {
      await pumpLocalizedScreen(
        tester,
        Scaffold(
          body: SizedBox(width: 200, child: RuviaQuickDays(controller: controller)),
        ),
      );

      final name = find.text("Übermorgen");
      final paragraph = tester.renderObject<RenderParagraph>(name);
      expect(paragraph.didExceedMaxLines, isFalse);
      expect(tester.getRect(name).right, lessThanOrEqualTo(tester.getRect(quickDay("ruviaQuickDayAfterTomorrow")).right));
      expect(tester.getRect(name).width, lessThan(paragraph.size.width));
    });

    testWidgets("reads each to a screen reader with its name and day", (tester) async {
      await pumpField(tester, quickDays: true);

      final short = MaterialLocalizations.of(tester.element(quickDay("ruviaQuickDayToday"))).formatShortMonthDay(today());
      expect(tester.getSemantics(quickDay("ruviaQuickDayToday")), isSemantics(isButton: true, label: "Heute, $short"));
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
                  RuviaDateField(label: "Tag", controller: controller, quickDays: true, clearable: true, helperText: "Ab heute"),
                  RuviaDateField(label: "Bis", controller: TextEditingController(), calendar: true, errorText: "Bitte einen Tag wählen"),
                  RuviaDateField(label: "Ab", controller: TextEditingController(), enabled: false),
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
