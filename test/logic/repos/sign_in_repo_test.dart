import "package:flutter_secure_storage/flutter_secure_storage.dart";
import "package:flutter_test/flutter_test.dart";
import "package:http/testing.dart";
import "package:ruvia_kit/ruvia_kit.dart";

import "../../helpers/fake_api.dart";

void main() {
  late FakeApi api;
  late GraphqlService graphqlService;
  late SignInRepo repo;

  setUp(() {
    FlutterSecureStorage.setMockInitialValues({});
    api = FakeApi();
    graphqlService = GraphqlService(endpoint: "http://localhost:4000/api/passenger", sessionStore: const SessionStore(), httpClient: MockClient(api.handle));
    repo = SignInRepo(graphqlService);
  });

  tearDown(() => graphqlService.close());

  group("requestSignInCode", () {
    test("sends the trimmed email and returns until when the code is valid", () async {
      api.answer(
        "RequestSignInCode",
        (_) => dataResponse({
          "requestSignInCode": {"expiresAt": "2026-12-10T09:10:00Z"},
        }),
      );

      final expiresAt = await repo.requestSignInCode(email: "  christian.froh+fahrgast@googlemail.com ");

      expect(api.requests.single.variables, {
        "input": {"email": "christian.froh+fahrgast@googlemail.com"},
      });
      expect(expiresAt, DateTime.utc(2026, 12, 10, 9, 10).toLocal());
    });

    test("passes on the API's error", () async {
      api.answer("RequestSignInCode", (_) => errorResponse("TooManyRequestsError", fields: {"retryAfter": 60}));

      await expectLater(repo.requestSignInCode(email: "a@b.de"), throwsA(isA<TooManyRequestsError>()));
    });
  });

  group("signIn", () {
    test("sends email and code and returns the session", () async {
      api.answer(
        "SignIn",
        (_) => dataResponse({
          "signIn": {
            "session": {
              "accessToken": "access-1",
              "accessTokenExpiresAt": "2026-12-10T09:15:00Z",
              "refreshToken": "refresh-1",
              "expiresAt": "2027-02-08T09:00:00Z",
            },
          },
        }),
      );

      final session = await repo.signIn(email: " christian.froh+fahrgast@googlemail.com", code: " 123456 ");

      expect(api.requests.single.variables, {
        "input": {"email": "christian.froh+fahrgast@googlemail.com", "code": "123456"},
      });
      expect(session.accessToken, "access-1");
      expect(session.refreshToken, "refresh-1");
    });

    test("passes on a refused code", () async {
      api.answer("SignIn", (_) => errorResponse("InvalidSignInCodeError"));

      await expectLater(repo.signIn(email: "a@b.de", code: "000000"), throwsA(isA<InvalidSignInCodeError>()));
    });
  });

  group("signOut", () {
    test("returns true once the API signed the session out", () async {
      api.answer(
        "SignOut",
        (_) => dataResponse({
          "signOut": {"signedOutAt": "2026-12-10T09:20:00Z"},
        }),
      );

      expect(await repo.signOut(), isTrue);
    });
  });

  group("me", () {
    test("returns the signed-in user", () async {
      api.answer(
        "Me",
        (_) => dataResponse({
          "me": {"id": "u-1", "email": "christian.froh+fahrgast@googlemail.com", "name": "Paula Fahrgast"},
        }),
      );

      expect(await repo.me(), const User(id: "u-1", email: "christian.froh+fahrgast@googlemail.com", name: "Paula Fahrgast"));
    });
  });
}
