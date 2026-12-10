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
    test("returns the signed-in user with their memberships", () async {
      api.answer(
        "Me",
        (_) => dataResponse({
          "me": {
            "id": "u-1",
            "email": "christian.froh+disponent@googlemail.com",
            "name": "Anja Petersen",
            "platformRole": null,
            "memberships": [
              {
                "id": "m-1",
                "role": "DISPATCHER",
                "organisation": {"id": "o-1", "name": "Landkreis Elbhausen", "kind": "AUTHORITY"},
                "tenant": {"id": "t-1", "name": "VLP"},
              },
            ],
          },
        }),
      );

      final user = await repo.me();

      expect(user.name, "Anja Petersen");
      expect(user.platformRole, isNull);
      expect(user.memberships.single.role, Role.dispatcher);
      expect(user.memberships.single.organisation, const Organisation(id: "o-1", name: "Landkreis Elbhausen", kind: OrganisationKind.authority));
      expect(user.memberships.single.tenant, const Tenant(id: "t-1", name: "VLP"));
      expect(api.requests.single.sentOperationName, "Me");
    });
  });
}
