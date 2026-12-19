import "package:flutter/material.dart";
import "package:flutter_test/flutter_test.dart";
import "package:ruvia_kit/ruvia_kit.dart";

import "../../../helpers/screen_test_harness.dart";

void main() {
  group("fromString", () {
    test("reads each value the API sends", () {
      expect(Role.fromString("PLATFORM_ADMIN"), Role.platformAdmin);
      expect(Role.fromString("ADMIN"), Role.admin);
      expect(Role.fromString("DISPATCHER"), Role.dispatcher);
      expect(Role.fromString("DRIVER"), Role.driver);
    });

    test("reads a value it does not know as undefined", () {
      expect(Role.fromString("AUDITOR"), Role.undefined);
    });
  });

  group("getName", () {
    Future<String> nameOf(WidgetTester tester, Role value) async {
      late String name;
      await pumpLocalizedScreen(
        tester,
        Builder(
          builder: (context) {
            name = value.getName(context);
            return const SizedBox.shrink();
          },
        ),
      );
      return name;
    }

    testWidgets("names each value in German", (tester) async {
      expect(await nameOf(tester, Role.platformAdmin), "Plattform-Administration");
      expect(await nameOf(tester, Role.admin), "Administration der Leitstelle");
      expect(await nameOf(tester, Role.dispatcher), "Disposition in der Leitstelle");
      expect(await nameOf(tester, Role.driver), "Fahrdienst");
      expect(await nameOf(tester, Role.undefined), "Andere Rolle");
    });
  });
}
