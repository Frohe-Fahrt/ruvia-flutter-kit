import "package:flutter_test/flutter_test.dart";
import "package:ruvia_kit/ruvia_kit.dart";

void main() {
  group("fromMap", () {
    test("reads id, email, name and roles", () {
      final user = User.fromMap({
        "id": "u-1",
        "email": "christian.froh+admin@googlemail.com",
        "name": "Anja Petersen",
        "roles": ["PLATFORM_ADMIN", "DISPATCHER"],
      });

      expect(user, const User(id: "u-1", email: "christian.froh+admin@googlemail.com", name: "Anja Petersen", roles: [Role.platformAdmin, Role.dispatcher]));
    });

    test("reads a passenger, who has no name yet and no role", () {
      final user = User.fromMap({"id": "u-1", "email": "christian.froh+fahrgast@googlemail.com", "name": null, "roles": []});

      expect(user.name, isNull);
      expect(user.roles, isEmpty);
    });

    test("reads a user without roles in the answer as one with none", () {
      final user = User.fromMap({"id": "u-1", "email": "christian.froh+fahrgast@googlemail.com", "name": "Paula Fahrgast"});

      expect(user, const User(id: "u-1", email: "christian.froh+fahrgast@googlemail.com", name: "Paula Fahrgast"));
    });

    test("keeps a role it does not know as undefined, beside the ones it knows", () {
      final user = User.fromMap({
        "id": "u-1",
        "email": "christian.froh+disponent@googlemail.com",
        "name": "Anja Petersen",
        "roles": ["DISPATCHER", "AUDITOR"],
      });

      expect(user.roles, [Role.dispatcher, Role.undefined]);
    });
  });

  group("copyWith", () {
    test("replaces only the fields given", () {
      const user = User(id: "u-1", email: "a@b.de", name: "A", roles: [Role.dispatcher]);

      expect(user.copyWith(name: "B"), const User(id: "u-1", email: "a@b.de", name: "B", roles: [Role.dispatcher]));
      expect(user.copyWith(roles: [Role.driver]), const User(id: "u-1", email: "a@b.de", name: "A", roles: [Role.driver]));
    });
  });

  group("props", () {
    test("tells two users apart by their roles", () {
      const dispatcher = User(id: "u-1", email: "a@b.de", roles: [Role.dispatcher]);
      const driver = User(id: "u-1", email: "a@b.de", roles: [Role.driver]);

      expect(dispatcher, isNot(driver));
    });
  });
}
