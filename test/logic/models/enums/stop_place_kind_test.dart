import "package:flutter/material.dart";
import "package:flutter_test/flutter_test.dart";
import "package:ruvia_kit/ruvia_kit.dart";

import "../../../helpers/screen_test_harness.dart";

void main() {
  group("fromString", () {
    test("reads each value the API sends", () {
      expect(StopPlaceKind.fromString("STOP"), StopPlaceKind.stop);
      expect(StopPlaceKind.fromString("VIRTUAL_STOP"), StopPlaceKind.virtualStop);
    });

    test("reads a value it does not know as undefined", () {
      expect(StopPlaceKind.fromString("FERRY_PIER"), StopPlaceKind.undefined);
    });
  });

  group("getName", () {
    Future<String> nameOf(WidgetTester tester, StopPlaceKind value, {Locale locale = const Locale("de")}) async {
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
      expect(await nameOf(tester, StopPlaceKind.stop), "Haltestelle");
      expect(await nameOf(tester, StopPlaceKind.virtualStop), "Virtuelle Haltestelle");
      expect(await nameOf(tester, StopPlaceKind.undefined), "Haltestelle");
    });

    testWidgets("names each value in English", (tester) async {
      expect(await nameOf(tester, StopPlaceKind.stop, locale: const Locale("en")), "Stop");
      expect(await nameOf(tester, StopPlaceKind.virtualStop, locale: const Locale("en")), "Virtual stop");
    });
  });
}
