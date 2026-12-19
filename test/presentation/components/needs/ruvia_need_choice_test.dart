import "package:flutter/material.dart";
import "package:flutter/services.dart";
import "package:flutter_test/flutter_test.dart";
import "package:ruvia_kit/ruvia_kit.dart";
import "package:ruvia_kit/testing.dart";

import "../../../helpers/screen_test_harness.dart";

void main() {
  Future<List<List<PassengerNeed>>> pumpChoice(
    WidgetTester tester, {
    List<PassengerNeed> choices = PassengerNeed.profileChoices,
    List<PassengerNeed> selected = const [],
    bool enabled = true,
  }) async {
    final changes = <List<PassengerNeed>>[];
    await pumpComponent(
      tester,
      SizedBox(
        width: 360,
        child: RuviaNeedChoice(choices: choices, selected: selected, enabled: enabled, onChanged: changes.add),
      ),
    );
    return changes;
  }

  group("RuviaNeedChoice", () {
    testWidgets("shows each choice with its name, its icon and whether it is chosen", (tester) async {
      await pumpChoice(tester, selected: const [PassengerNeed.walkingAid]);

      expect(find.text("Rollstuhl"), findsOneWidget);
      expect(find.text("Assistenzhund"), findsOneWidget);
      expect(find.text("Begleitperson"), findsNothing);
      expect(find.byIcon(Icons.assist_walker), findsOneWidget);
      expect(tester.widget<Checkbox>(find.descendant(of: find.byKey(const Key("need-WALKING_AID")), matching: find.byType(Checkbox))).value, isTrue);
      expect(tester.widget<Checkbox>(find.descendant(of: find.byKey(const Key("need-WHEELCHAIR")), matching: find.byType(Checkbox))).value, isFalse);
    });

    testWidgets("offers only the choices it is given", (tester) async {
      await pumpChoice(tester, choices: PassengerNeed.rideChoices);

      expect(find.text("Rollstuhl"), findsNothing);
      expect(find.byType(Checkbox), findsNWidgets(4));
    });

    testWidgets("adds a need tapped, in the order of the choices", (tester) async {
      final changes = await pumpChoice(tester, selected: const [PassengerNeed.assistanceDog]);

      await tester.tap(find.text("Hilfe beim Ein- und Aussteigen"));

      expect(changes, [
        [PassengerNeed.helpToBoard, PassengerNeed.assistanceDog],
      ]);
    });

    testWidgets("removes a chosen need tapped again", (tester) async {
      final changes = await pumpChoice(tester, selected: const [PassengerNeed.helpToBoard, PassengerNeed.assistanceDog]);

      await tester.tap(find.byKey(const Key("need-ASSISTANCE_DOG")));

      expect(changes, [
        [PassengerNeed.helpToBoard],
      ]);
    });

    testWidgets("toggles through the checkbox itself too, which shows as enabled", (tester) async {
      final changes = await pumpChoice(tester);

      expect(tester.widget<Checkbox>(find.descendant(of: find.byKey(const Key("need-ASSISTANCE_DOG")), matching: find.byType(Checkbox))).onChanged, isNotNull);

      await tester.tap(find.descendant(of: find.byKey(const Key("need-ASSISTANCE_DOG")), matching: find.byType(Checkbox)));

      expect(changes, [
        [PassengerNeed.assistanceDog],
      ]);
    });

    testWidgets("passes on nothing while disabled", (tester) async {
      final changes = await pumpChoice(tester, enabled: false);

      await tester.tap(find.text("Rollstuhl"));

      expect(changes, isEmpty);
      expect(tester.widget<Checkbox>(find.descendant(of: find.byKey(const Key("need-WHEELCHAIR")), matching: find.byType(Checkbox))).onChanged, isNull);
    });

    testWidgets("gives each row the height of a tap target", (tester) async {
      await pumpChoice(tester);

      expect(tester.getSize(find.byKey(const Key("need-WHEELCHAIR"))).height, greaterThanOrEqualTo(RuviaSize.control));
    });

    testWidgets("lets a keyboard reach each need once and toggle it", (tester) async {
      final changes = await pumpChoice(tester);

      await tester.sendKeyEvent(LogicalKeyboardKey.tab);
      await tester.pump();
      await tester.sendKeyEvent(LogicalKeyboardKey.tab);
      await tester.pump();
      await tester.sendKeyEvent(LogicalKeyboardKey.enter);
      await tester.pump();

      expect(changes, [
        [PassengerNeed.walkingAid],
      ]);
    });

    testWidgets("tells a screen reader each need's name and whether it is chosen", (tester) async {
      final handle = tester.ensureSemantics();
      await pumpChoice(tester, selected: const [PassengerNeed.wheelchair]);

      expect(
        tester.getSemantics(find.byKey(const Key("need-WHEELCHAIR"))),
        isSemantics(label: "Rollstuhl", hasCheckedState: true, isChecked: true, hasEnabledState: true, isEnabled: true, hasTapAction: true),
      );
      expect(tester.getSemantics(find.byKey(const Key("need-ASSISTANCE_DOG"))), isSemantics(label: "Assistenzhund", hasCheckedState: true, isChecked: false));
      handle.dispose();
    });
  });

  group("accessibility", () {
    testWidgets("passes the accessibility checks in light and dark, and with text at 200 %", (tester) async {
      await expectAccessibleInEveryMode(
        tester,
        (theme) => pumpComponent(
          tester,
          SingleChildScrollView(
            child: SizedBox(
              width: 360,
              child: RuviaNeedChoice(choices: PassengerNeed.profileChoices, selected: const [PassengerNeed.walkingAid], onChanged: (_) {}),
            ),
          ),
          theme: theme,
        ),
      );
    });
  });
}
