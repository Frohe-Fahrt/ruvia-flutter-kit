import "package:flutter/material.dart";
import "package:flutter_test/flutter_test.dart";
import "package:ruvia_kit/ruvia_kit.dart";

import "../../../helpers/screen_test_harness.dart";

void main() {
  group("fromString", () {
    test("reads each value the API sends", () {
      expect(AnnouncementKind.fromString("INFORMATION"), AnnouncementKind.information);
      expect(AnnouncementKind.fromString("DISRUPTION"), AnnouncementKind.disruption);
    });

    test("reads a value it does not know as undefined", () {
      expect(AnnouncementKind.fromString("STRIKE"), AnnouncementKind.undefined);
    });
  });

  group("choices", () {
    test("offers information first, then a restriction, and never undefined", () {
      expect(AnnouncementKind.choices, [AnnouncementKind.information, AnnouncementKind.disruption]);
    });
  });

  group("getName", () {
    Future<String> nameOf(WidgetTester tester, AnnouncementKind value, {Locale locale = const Locale("de")}) async {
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
      expect(await nameOf(tester, AnnouncementKind.information), "Information");
      expect(await nameOf(tester, AnnouncementKind.disruption), "Einschränkung");
      expect(await nameOf(tester, AnnouncementKind.undefined), "Hinweis");
    });

    testWidgets("names each value in English", (tester) async {
      expect(await nameOf(tester, AnnouncementKind.information, locale: const Locale("en")), "Information");
      expect(await nameOf(tester, AnnouncementKind.disruption, locale: const Locale("en")), "Restriction");
      expect(await nameOf(tester, AnnouncementKind.undefined, locale: const Locale("en")), "Notice");
    });
  });
}
