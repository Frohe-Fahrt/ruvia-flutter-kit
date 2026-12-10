import "package:flutter/material.dart";
import "package:flutter_test/flutter_test.dart";
import "package:ruvia_kit/ruvia_kit.dart";

import "../../../helpers/screen_test_harness.dart";

void main() {
  group("fromString", () {
    test("reads each value the API sends", () {
      expect(PlatformRole.fromString("PLATFORM_ADMIN"), PlatformRole.platformAdmin);
    });

    test("reads a value it does not know as undefined", () {
      expect(PlatformRole.fromString("SUPPORT"), PlatformRole.undefined);
    });
  });

  group("getName", () {
    Future<String> nameOf(WidgetTester tester, PlatformRole value) async {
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
      expect(await nameOf(tester, PlatformRole.platformAdmin), "Plattform-Administration");
      expect(await nameOf(tester, PlatformRole.undefined), "Andere Plattformrolle");
    });
  });
}
