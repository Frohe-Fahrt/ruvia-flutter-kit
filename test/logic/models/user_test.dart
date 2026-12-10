import "package:flutter_test/flutter_test.dart";
import "package:ruvia_kit/ruvia_kit.dart";

void main() {
  group("fromMap", () {
    test("reads id, email and name", () {
      final user = User.fromMap({"id": "u-1", "email": "christian.froh+fahrgast@googlemail.com", "name": "Paula Fahrgast"});

      expect(user, const User(id: "u-1", email: "christian.froh+fahrgast@googlemail.com", name: "Paula Fahrgast"));
    });

    test("leaves the name empty when the user has none", () {
      final user = User.fromMap({"id": "u-1", "email": "christian.froh+fahrgast@googlemail.com", "name": null});

      expect(user.name, isNull);
    });
  });

  group("copyWith", () {
    test("replaces only the fields given", () {
      const user = User(id: "u-1", email: "a@b.de", name: "A");

      expect(user.copyWith(name: "B"), const User(id: "u-1", email: "a@b.de", name: "B"));
    });
  });
}
