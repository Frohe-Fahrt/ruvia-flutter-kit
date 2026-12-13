import "package:flutter_secure_storage/flutter_secure_storage.dart";
import "package:flutter_test/flutter_test.dart";
import "package:http/testing.dart";
import "package:ruvia_kit/ruvia_kit.dart";

import "../../helpers/fake_api.dart";

void main() {
  late FakeApi api;
  late GraphqlService graphqlService;
  late AuthRepo repo;

  setUp(() {
    FlutterSecureStorage.setMockInitialValues({});
    api = FakeApi();
    RuviaConstants.apiBaseUrl = "http://localhost:4000/api/passenger";
    graphqlService = GraphqlService(httpClient: MockClient(api.handle));
    repo = AuthRepo(graphqlService);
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

      final expiresAt = await repo.requestSignInCode("  christian.froh+fahrgast@googlemail.com ");

      expect(api.requests.single.sentOperationName, "RequestSignInCode");
      expect(api.requests.single.variables, {
        "input": {"email": "christian.froh+fahrgast@googlemail.com"},
      });
      expect(expiresAt, DateTime.utc(2026, 12, 10, 9, 10).toLocal());
    });

    test("passes on the API's error", () async {
      api.answer("RequestSignInCode", (_) => errorResponse("TooManyRequestsError", fields: {"retryAfter": 60}));

      await expectLater(repo.requestSignInCode("a@b.de"), throwsA(isA<TooManyRequestsError>()));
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

      expect(api.requests.single.sentOperationName, "SignIn");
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

  group("signInWithPassword", () {
    test("sends the trimmed username and password and returns the session", () async {
      api.answer(
        "SignInWithPassword",
        (_) => dataResponse({
          "signInWithPassword": {
            "session": {
              "accessToken": "access-2",
              "accessTokenExpiresAt": "2026-12-13T09:15:00Z",
              "refreshToken": "refresh-2",
              "expiresAt": "2027-02-11T09:00:00Z",
            },
          },
        }),
      );

      final session = await repo.signInWithPassword(username: " erikakrueger ", password: " sonnig-ahorn-27 ");

      expect(api.requests.single.sentOperationName, "SignInWithPassword");
      expect(api.requests.single.variables, {
        "input": {"username": "erikakrueger", "password": "sonnig-ahorn-27"},
      });
      expect(session.accessToken, "access-2");
      expect(session.refreshToken, "refresh-2");
    });

    test("passes on refused credentials", () async {
      api.answer("SignInWithPassword", (_) => errorResponse("InvalidCredentialsError"));

      await expectLater(repo.signInWithPassword(username: "erikakrueger", password: "falsch-falsch-00"), throwsA(isA<InvalidCredentialsError>()));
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
      expect(api.requests.single.sentOperationName, "SignOut");
    });
  });
}
