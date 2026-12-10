import "package:flutter_test/flutter_test.dart";
import "package:ruvia_kit/ruvia_kit.dart";

void main() {
  group("fromMap", () {
    test("reads id, name and kind", () {
      final organisation = Organisation.fromMap({"id": "o-1", "name": "Landkreis Elbhausen", "kind": "AUTHORITY"});

      expect(organisation, const Organisation(id: "o-1", name: "Landkreis Elbhausen", kind: OrganisationKind.authority));
    });
  });

  group("copyWith", () {
    test("replaces only the fields given", () {
      const organisation = Organisation(id: "o-1", name: "Landkreis Elbhausen", kind: OrganisationKind.authority);

      expect(
        organisation.copyWith(kind: OrganisationKind.operator),
        const Organisation(id: "o-1", name: "Landkreis Elbhausen", kind: OrganisationKind.operator),
      );
    });
  });
}
