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
    test("returns the signed-in user", () async {
      api.answer(
        "Me",
        (_) => dataResponse({
          "me": {"id": "u-1", "email": "christian.froh+fahrgast@googlemail.com", "name": "Paula Fahrgast"},
        }),
      );

      expect(await repo.me(), const User(id: "u-1", email: "christian.froh+fahrgast@googlemail.com", name: "Paula Fahrgast"));
      expect(api.requests.single.sentOperationName, "Me");
    });
  });
}
