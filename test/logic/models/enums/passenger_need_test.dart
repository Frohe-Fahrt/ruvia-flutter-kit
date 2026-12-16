import "package:flutter/material.dart";
import "package:flutter_test/flutter_test.dart";
import "package:ruvia_kit/ruvia_kit.dart";

import "../../../helpers/screen_test_harness.dart";

void main() {
  group("fromString", () {
    test("reads each value the API sends", () {
      expect(PassengerNeed.fromString("WHEELCHAIR"), PassengerNeed.wheelchair);
      expect(PassengerNeed.fromString("WALKING_AID"), PassengerNeed.walkingAid);
      expect(PassengerNeed.fromString("MORE_TIME_TO_BOARD"), PassengerNeed.moreTimeToBoard);
      expect(PassengerNeed.fromString("HELP_TO_BOARD"), PassengerNeed.helpToBoard);
      expect(PassengerNeed.fromString("ASSISTANCE_DOG"), PassengerNeed.assistanceDog);
    });

    test("reads a companion as undefined: a companion rides as a passenger, not as a need", () {
      expect(PassengerNeed.fromString("COMPANION"), PassengerNeed.undefined);
    });

    test("reads a value it does not know as undefined", () {
      expect(PassengerNeed.fromString("OXYGEN"), PassengerNeed.undefined);
    });
  });

  group("listFromStrings", () {
    test("reads each value of the list in its order", () {
      expect(PassengerNeed.listFromStrings(["HELP_TO_BOARD", "ASSISTANCE_DOG"]), [PassengerNeed.helpToBoard, PassengerNeed.assistanceDog]);
    });

    test("reads null as no needs", () {
      expect(PassengerNeed.listFromStrings(null), isEmpty);
    });
  });

  group("profileChoices and rideChoices", () {
    test("a profile offers all five needs, a ride all but the wheelchair, never undefined", () {
      expect(PassengerNeed.profileChoices, [
        PassengerNeed.wheelchair,
        PassengerNeed.walkingAid,
        PassengerNeed.moreTimeToBoard,
        PassengerNeed.helpToBoard,
        PassengerNeed.assistanceDog,
      ]);
      expect(PassengerNeed.rideChoices, [PassengerNeed.walkingAid, PassengerNeed.moreTimeToBoard, PassengerNeed.helpToBoard, PassengerNeed.assistanceDog]);
    });
  });

  group("ofRide", () {
    test("puts the wheelchair first when the ride carries one", () {
      expect(PassengerNeed.ofRide([PassengerNeed.helpToBoard], wheelchairs: 1), [PassengerNeed.wheelchair, PassengerNeed.helpToBoard]);
    });

    test("shows no wheelchair when the ride carries none", () {
      expect(PassengerNeed.ofRide([PassengerNeed.helpToBoard]), [PassengerNeed.helpToBoard]);
    });

    test("shows the wheelchair once when the needs hold it too", () {
      expect(PassengerNeed.ofRide([PassengerNeed.wheelchair, PassengerNeed.assistanceDog], wheelchairs: 2), [
        PassengerNeed.wheelchair,
        PassengerNeed.assistanceDog,
      ]);
    });
  });

  group("getName", () {
    Future<String> nameOf(WidgetTester tester, PassengerNeed value, {Locale locale = const Locale("de")}) async {
      late String name;
      await pumpLocalizedScreen(
        tester,
        Builder(
          builder: (context) {
            name = value.getName(context);
            return const SizedBox.shrink();
          },
        ),
        locale: locale,
      );
      return name;
    }

    testWidgets("names each value in German", (tester) async {
      expect(await nameOf(tester, PassengerNeed.wheelchair), "Rollstuhl");
      expect(await nameOf(tester, PassengerNeed.walkingAid), "Rollator oder Gehhilfe");
      expect(await nameOf(tester, PassengerNeed.moreTimeToBoard), "Mehr Zeit beim Ein- und Aussteigen");
      expect(await nameOf(tester, PassengerNeed.helpToBoard), "Hilfe beim Ein- und Aussteigen");
      expect(await nameOf(tester, PassengerNeed.assistanceDog), "Assistenzhund");
      expect(await nameOf(tester, PassengerNeed.undefined), "Andere Unterstützung");
    });

    testWidgets("names each value in English", (tester) async {
      const en = Locale("en");
      expect(await nameOf(tester, PassengerNeed.wheelchair, locale: en), "Wheelchair");
      expect(await nameOf(tester, PassengerNeed.walkingAid, locale: en), "Rollator or walking aid");
      expect(await nameOf(tester, PassengerNeed.moreTimeToBoard, locale: en), "More time to get in and out");
      expect(await nameOf(tester, PassengerNeed.helpToBoard, locale: en), "Help to get in and out");
      expect(await nameOf(tester, PassengerNeed.assistanceDog, locale: en), "Assistance dog");
      expect(await nameOf(tester, PassengerNeed.undefined, locale: en), "Other support");
    });
  });

  group("icon", () {
    test("gives each need its own icon", () {
      final icons = {for (final need in PassengerNeed.values) need.icon};
      expect(icons, hasLength(PassengerNeed.values.length));
      expect(PassengerNeed.wheelchair.icon, Icons.accessible);
      expect(PassengerNeed.walkingAid.icon, Icons.assist_walker);
      expect(PassengerNeed.assistanceDog.icon, Icons.pets_outlined);
    });
  });
}
