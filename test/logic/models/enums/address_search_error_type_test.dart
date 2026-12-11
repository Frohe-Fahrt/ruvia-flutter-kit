import "package:flutter/material.dart";
import "package:flutter_test/flutter_test.dart";
import "package:ruvia_kit/ruvia_kit.dart";

import "../../../helpers/screen_test_harness.dart";

void main() {
  group("of", () {
    test("names each error the address search expects", () {
      expect(AddressSearchErrorType.of(const NetworkError("offline")), AddressSearchErrorType.noConnection);
      expect(AddressSearchErrorType.of(const ServiceUnavailableError("geocoding")), AddressSearchErrorType.unavailable);
      expect(AddressSearchErrorType.of(const OutsideAreaError("far")), AddressSearchErrorType.outsideArea);
    });

    test("counts any other error as a failed lookup", () {
      expect(AddressSearchErrorType.of(const NotFoundError("no service")), AddressSearchErrorType.failed);
      expect(AddressSearchErrorType.of(const UnhandledError("boom")), AddressSearchErrorType.failed);
    });
  });

  group("getMessage", () {
    testWidgets("says what went wrong in German", (tester) async {
      late BuildContext context;
      await pumpComponent(tester, Builder(builder: (builderContext) => Text("x", key: Key("${context = builderContext}"))));

      expect(AddressSearchErrorType.noConnection.getMessage(context), "Keine Verbindung. Bitte prüfen Sie Ihr Internet und versuchen Sie es noch einmal.");
      expect(AddressSearchErrorType.unavailable.getMessage(context), "Die Adresssuche antwortet gerade nicht. Bitte versuchen Sie es gleich noch einmal.");
      expect(AddressSearchErrorType.outsideArea.getMessage(context), "Hier ist keine Adresse in der Nähe.");
      expect(AddressSearchErrorType.failed.getMessage(context), "Die Suche hat nicht geklappt. Bitte versuchen Sie es noch einmal.");
    });
  });
}
