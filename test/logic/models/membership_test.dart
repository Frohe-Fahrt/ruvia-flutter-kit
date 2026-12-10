import "package:flutter_test/flutter_test.dart";
import "package:ruvia_kit/ruvia_kit.dart";

void main() {
  group("fromMap", () {
    test("reads the role with its organisation and tenant", () {
      final membership = Membership.fromMap({
        "id": "m-1",
        "role": "DISPATCHER",
        "organisation": {"id": "o-1", "name": "Landkreis Elbhausen", "kind": "AUTHORITY"},
        "tenant": {"id": "t-1", "name": "VLP"},
      });

      expect(
        membership,
        const Membership(
          id: "m-1",
          role: Role.dispatcher,
          organisation: Organisation(id: "o-1", name: "Landkreis Elbhausen", kind: OrganisationKind.authority),
          tenant: Tenant(id: "t-1", name: "VLP"),
        ),
      );
    });
  });

  group("copyWith", () {
    test("replaces only the fields given", () {
      const membership = Membership(
        id: "m-1",
        role: Role.dispatcher,
        organisation: Organisation(id: "o-1", name: "Landkreis Elbhausen", kind: OrganisationKind.authority),
        tenant: Tenant(id: "t-1", name: "VLP"),
      );

      expect(membership.copyWith(role: Role.driver).role, Role.driver);
      expect(membership.copyWith(role: Role.driver).organisation, membership.organisation);
    });
  });
}
