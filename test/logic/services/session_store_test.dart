import "dart:convert";

import "package:flutter_secure_storage/flutter_secure_storage.dart";
import "package:flutter_test/flutter_test.dart";
import "package:ruvia_kit/ruvia_kit.dart";

void main() {
  const store = SessionStore();
  const storage = FlutterSecureStorage();

  setUp(() => FlutterSecureStorage.setMockInitialValues({}));

  group("read", () {
    test("returns null when nothing is stored", () async {
      expect(await store.read(), isNull);
    });

    test("returns the session written before", () async {
      await store.write(_session());

      expect(await store.read(), _session());
    });

    test("drops a stored value it cannot read and returns null", () async {
      FlutterSecureStorage.setMockInitialValues({"ruvia_session": "not json"});

      expect(await store.read(), isNull);
      expect(await storage.read(key: "ruvia_session"), isNull);
    });

    test("drops a stored session that misses a field", () async {
      FlutterSecureStorage.setMockInitialValues({
        "ruvia_session": jsonEncode({"accessToken": "a"}),
      });

      expect(await store.read(), isNull);
    });
  });

  group("delete", () {
    test("removes the stored session", () async {
      await store.write(_session());

      await store.delete();

      expect(await store.read(), isNull);
    });
  });
}

Session _session() => Session(
  accessToken: "access-1",
  accessTokenExpiresAt: DateTime.utc(2026, 12, 10, 9, 15).toLocal(),
  refreshToken: "refresh-1",
  expiresAt: DateTime.utc(2027, 2, 8, 9).toLocal(),
);
