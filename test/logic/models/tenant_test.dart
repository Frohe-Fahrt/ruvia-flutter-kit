import "package:flutter_test/flutter_test.dart";
import "package:ruvia_kit/ruvia_kit.dart";

void main() {
  group("fromMap", () {
    test("reads id and name", () {
      expect(Tenant.fromMap({"id": "t-1", "name": "VLP"}), const Tenant(id: "t-1", name: "VLP"));
    });
  });

  group("copyWith", () {
    test("replaces only the fields given", () {
      expect(const Tenant(id: "t-1", name: "VLP").copyWith(name: "VLP Ludwigslust"), const Tenant(id: "t-1", name: "VLP Ludwigslust"));
    });
  });
}
