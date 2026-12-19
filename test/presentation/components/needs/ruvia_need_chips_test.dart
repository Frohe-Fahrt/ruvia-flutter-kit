import "package:flutter/material.dart";
import "package:flutter_test/flutter_test.dart";
import "package:ruvia_kit/ruvia_kit.dart";
import "package:ruvia_kit/testing.dart";

import "../../../helpers/screen_test_harness.dart";

void main() {
  group("RuviaNeedChips", () {
    testWidgets("shows a pill with icon and name for each need, the wheelchair first", (tester) async {
      await pumpComponent(tester, const RuviaNeedChips(needs: [PassengerNeed.helpToBoard], wheelchairs: 1));

      expect(find.text("Rollstuhl"), findsOneWidget);
      expect(find.text("Hilfe beim Ein- und Aussteigen"), findsOneWidget);
      expect(find.byIcon(Icons.accessible), findsOneWidget);
      expect(find.byIcon(Icons.back_hand_outlined), findsOneWidget);
      expect(
        tester.getTopLeft(find.byKey(const Key("needChip-WHEELCHAIR"))).dx,
        lessThan(tester.getTopLeft(find.byKey(const Key("needChip-HELP_TO_BOARD"))).dx),
      );
    });

    testWidgets("colours the pill as a track", (tester) async {
      await pumpComponent(tester, const RuviaNeedChips(needs: [PassengerNeed.walkingAid]));

      final decoration =
          tester.widget<Container>(find.descendant(of: find.byKey(const Key("needChip-WALKING_AID")), matching: find.byType(Container)).first).decoration
              as BoxDecoration;
      expect(decoration.color, RuviaColors.light.track);
      expect(decoration.borderRadius, BorderRadius.circular(RuviaRadius.full));
    });

    testWidgets("shows nothing for a ride without needs or wheelchairs", (tester) async {
      await pumpComponent(tester, const RuviaNeedChips(needs: []));

      expect(find.byType(Wrap), findsNothing);
    });

    testWidgets("wraps long names onto further lines on a narrow screen", (tester) async {
      await pumpComponent(tester, const SizedBox(width: 240, child: RuviaNeedChips(needs: PassengerNeed.rideChoices)));

      expect(tester.takeException(), isNull);
      expect(
        tester.getTopLeft(find.byKey(const Key("needChip-ASSISTANCE_DOG"))).dy,
        greaterThan(tester.getTopLeft(find.byKey(const Key("needChip-WALKING_AID"))).dy),
      );
    });

    testWidgets("reads each need's name to a screen reader, without the icon", (tester) async {
      final handle = tester.ensureSemantics();
      await pumpComponent(tester, const RuviaNeedChips(needs: [PassengerNeed.assistanceDog]));

      expect(find.bySemanticsLabel("Assistenzhund"), findsOneWidget);
      handle.dispose();
    });
  });

  group("accessibility", () {
    testWidgets("passes the accessibility checks in light and dark, and with text at 200 %", (tester) async {
      await expectAccessibleInEveryMode(
        tester,
        (theme) => pumpComponent(tester, const RuviaNeedChips(needs: [PassengerNeed.walkingAid, PassengerNeed.wheelchair], wheelchairs: 1), theme: theme),
      );
    });
  });
}
