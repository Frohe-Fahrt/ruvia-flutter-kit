import "package:flutter_test/flutter_test.dart";
import "package:ruvia_kit/ruvia_kit.dart";

void main() {
  group("fromMap", () {
    test("reads the tokens and both expiries as local times", () {
      final session = Session.fromMap(_sessionMap());

      expect(session.accessToken, "access-1");
      expect(session.refreshToken, "refresh-1");
      expect(session.accessTokenExpiresAt, DateTime.utc(2026, 12, 10, 9, 15).toLocal());
      expect(session.accessTokenExpiresAt.isUtc, isFalse);
      expect(session.expiresAt, DateTime.utc(2027, 2, 8, 9).toLocal());
    });

    test("reads no sign-in id from the API's session, which has none", () {
      expect(Session.fromMap(_sessionMap()).signInId, isNull);
    });
  });

  group("toMap", () {
    test("round-trips through fromMap", () {
      final session = Session.fromMap(_sessionMap());

      expect(Session.fromMap(session.toMap()), session);
    });

    test("round-trips the sign-in id", () {
      final session = Session.fromMap(_sessionMap()).copyWith(signInId: "sign-in-1");

      expect(Session.fromMap(session.toMap()).signInId, "sign-in-1");
    });

    test("leaves out a sign-in id the session has not", () {
      expect(Session.fromMap(_sessionMap()).toMap().containsKey("signInId"), isFalse);
    });
  });

  group("copyWith", () {
    test("replaces only the fields given", () {
      final session = Session.fromMap(_sessionMap());

      final copy = session.copyWith(accessToken: "access-2");

      expect(copy.accessToken, "access-2");
      expect(copy.refreshToken, session.refreshToken);
      expect(copy.expiresAt, session.expiresAt);
    });
  });
}

Map<String, dynamic> _sessionMap() => {
  "accessToken": "access-1",
  "accessTokenExpiresAt": "2026-12-10T09:15:00Z",
  "refreshToken": "refresh-1",
  "expiresAt": "2027-02-08T09:00:00Z",
};
