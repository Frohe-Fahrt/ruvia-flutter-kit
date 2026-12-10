import "package:flutter_test/flutter_test.dart";
import "package:ruvia_kit/ruvia_kit.dart";

void main() {
  group("fromMap", () {
    test("reads id, email, name, platform role and memberships", () {
      final user = User.fromMap({
        "id": "u-1",
        "email": "christian.froh+disponent@googlemail.com",
        "name": "Anja Petersen",
        "platformRole": "PLATFORM_ADMIN",
        "memberships": [
          {
            "id": "m-1",
            "role": "DISPATCHER",
            "organisation": {"id": "o-1", "name": "Landkreis Elbhausen", "kind": "AUTHORITY"},
            "tenant": {"id": "t-1", "name": "VLP"},
          },
        ],
      });

      expect(
        user,
        const User(
          id: "u-1",
          email: "christian.froh+disponent@googlemail.com",
          name: "Anja Petersen",
          platformRole: PlatformRole.platformAdmin,
          memberships: [
            Membership(
              id: "m-1",
              role: Role.dispatcher,
              organisation: Organisation(id: "o-1", name: "Landkreis Elbhausen", kind: OrganisationKind.authority),
              tenant: Tenant(id: "t-1", name: "VLP"),
            ),
          ],
        ),
      );
    });

    test("leaves name and platform role empty when the user has none", () {
      final user = User.fromMap({"id": "u-1", "email": "christian.froh+fahrgast@googlemail.com", "name": null, "platformRole": null, "memberships": []});

      expect(user.name, isNull);
      expect(user.platformRole, isNull);
      expect(user.memberships, isEmpty);
    });

    test("reads a user without memberships in the answer as one with none", () {
      final user = User.fromMap({"id": "u-1", "email": "christian.froh+fahrgast@googlemail.com", "name": "Paula Fahrgast"});

      expect(user, const User(id: "u-1", email: "christian.froh+fahrgast@googlemail.com", name: "Paula Fahrgast"));
    });
  });

  group("copyWith", () {
    test("replaces only the fields given", () {
      const user = User(id: "u-1", email: "a@b.de", name: "A");

      expect(user.copyWith(name: "B"), const User(id: "u-1", email: "a@b.de", name: "B"));
      expect(user.copyWith(platformRole: PlatformRole.platformAdmin).platformRole, PlatformRole.platformAdmin);
    });
  });
}
