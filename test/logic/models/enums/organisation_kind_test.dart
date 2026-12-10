import "package:flutter/material.dart";
import "package:flutter_test/flutter_test.dart";
import "package:ruvia_kit/ruvia_kit.dart";

import "../../../helpers/screen_test_harness.dart";

void main() {
  group("fromString", () {
    test("reads each value the API sends", () {
      expect(OrganisationKind.fromString("AUTHORITY"), OrganisationKind.authority);
      expect(OrganisationKind.fromString("OPERATOR"), OrganisationKind.operator);
    });

    test("reads a value it does not know as undefined", () {
      expect(OrganisationKind.fromString("WORKSHOP"), OrganisationKind.undefined);
    });
  });

  group("getName", () {
    Future<String> nameOf(WidgetTester tester, OrganisationKind value) async {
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
      expect(await nameOf(tester, OrganisationKind.authority), "Auftraggeber");
      expect(await nameOf(tester, OrganisationKind.operator), "Verkehrsunternehmen");
      expect(await nameOf(tester, OrganisationKind.undefined), "Organisation");
    });
  });
}
