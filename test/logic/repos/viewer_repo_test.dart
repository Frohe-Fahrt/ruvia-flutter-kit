import "package:flutter_secure_storage/flutter_secure_storage.dart";
import "package:flutter_test/flutter_test.dart";
import "package:http/testing.dart";
import "package:ruvia_kit/ruvia_kit.dart";

import "../../helpers/fake_api.dart";

void main() {
  late FakeApi api;
  late GraphqlService graphqlService;
  late ViewerRepo repo;

  setUp(() {
    FlutterSecureStorage.setMockInitialValues({});
    api = FakeApi();
    RuviaConstants.apiBaseUrl = "http://localhost:4000/api/passenger";
    graphqlService = GraphqlService(httpClient: MockClient(api.handle));
    repo = ViewerRepo(graphqlService);
  });

  tearDown(() => graphqlService.close());

  group("me", () {
    test("returns the signed-in user with their roles", () async {
      api.answer(
        "Me",
        (_) => dataResponse({
          "me": {
            "id": "u-1",
            "email": "christian.froh+disponent@googlemail.com",
            "name": "Anja Petersen",
            "roles": ["DISPATCHER"],
          },
        }),
      );

      final user = await repo.me();

      expect(user, const User(id: "u-1", email: "christian.froh+disponent@googlemail.com", name: "Anja Petersen", roles: [Role.dispatcher]));
      expect(api.requests.single.sentOperationName, "Me");
    });

    test("returns a driver who signs in with a username and has no email", () async {
      api.answer(
        "Me",
        (_) => dataResponse({
          "me": {
            "id": "u-2",
            "email": null,
            "name": "Erika Krüger",
            "username": "erikakrueger",
            "roles": ["DRIVER"],
          },
        }),
      );

      final user = await repo.me();

      expect(user, const User(id: "u-2", name: "Erika Krüger", username: "erikakrueger", roles: [Role.driver]));
    });

    test("asks for the fields the API has: id, email, name, username and roles", () async {
      api.answer(
        "Me",
        (_) => dataResponse({
          "me": {"id": "u-1", "email": "christian.froh+fahrgast@googlemail.com", "name": null, "roles": []},
        }),
      );

      await repo.me();

      final selection = RegExp(r"me\s*\{([^}]*)\}").firstMatch(api.requests.single.query)!.group(1)!;
      // The GraphQL client adds __typename to every selection.
      final fields = selection.trim().split(RegExp(r"\s+")).where((field) => field != "__typename");
      expect(fields, ["id", "email", "name", "username", "roles"]);
    });
  });
}
