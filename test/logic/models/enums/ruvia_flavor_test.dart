import "package:flutter_test/flutter_test.dart";
import "package:ruvia_kit/ruvia_kit.dart";

void main() {
  group("fromParameter", () {
    test("reads each flavor an entry file passes", () {
      expect(RuviaFlavor.fromParameter("local"), RuviaFlavor.local);
      expect(RuviaFlavor.fromParameter("stg"), RuviaFlavor.stg);
      expect(RuviaFlavor.fromParameter("prod"), RuviaFlavor.prod);
    });

    test("refuses a name it does not know instead of falling back to the local API", () {
      expect(() => RuviaFlavor.fromParameter("staging"), throwsArgumentError);
      expect(() => RuviaFlavor.fromParameter(""), throwsArgumentError);
    });
  });
}
