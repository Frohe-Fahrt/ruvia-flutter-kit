import "package:flutter_secure_storage/flutter_secure_storage.dart";
import "package:flutter_test/flutter_test.dart";
import "package:http/testing.dart";
import "package:ruvia_kit/ruvia_kit.dart";

import "../../helpers/fake_api.dart";

void main() {
  late FakeApi api;
  late GraphqlService graphqlService;
  late StopPlaceRepo repo;

  setUp(() {
    FlutterSecureStorage.setMockInitialValues({});
    api = FakeApi();
    RuviaConstants.apiBaseUrl = "http://localhost:4000/api/passenger";
    graphqlService = GraphqlService(httpClient: MockClient(api.handle));
    repo = StopPlaceRepo(graphqlService);
  });

  tearDown(() => graphqlService.close());

  group("nearbyStopPlaces", () {
    test("asks for the stop places near the point for the service, and returns them in the API's order", () async {
      api.answer(
        "NearbyStopPlaces",
        (_) => dataResponse({
          "nearbyStopPlaces": [
            {
              "stopPlace": {"id": "sp-1", "name": "Hagenow, Markt", "kind": "STOP", "nationalId": "de:13076:3120", "latitude": 53.4321, "longitude": 11.1877},
              "walkMetres": 280,
              "walkSeconds": 202,
            },
            {
              "stopPlace": {
                "id": "sp-2",
                "name": "Lange Straße/Ecke Kirchstraße",
                "kind": "VIRTUAL_STOP",
                "nationalId": null,
                "latitude": 53.43,
                "longitude": 11.19,
              },
              "walkMetres": 350,
              "walkSeconds": 252,
            },
          ],
        }),
      );

      final stopPlaces = await repo.nearbyStopPlaces("svc-1", 53.4301, 11.1857);

      expect(
        [for (final nearby in stopPlaces) (nearby.stopPlace.id, nearby.stopPlace.kind, nearby.walkMetres)],
        [("sp-1", StopPlaceKind.stop, 280), ("sp-2", StopPlaceKind.virtualStop, 350)],
      );
      expect(api.requests.single.sentOperationName, "NearbyStopPlaces");
      expect(api.requests.single.variables, {"onDemandServiceId": "svc-1", "latitude": 53.4301, "longitude": 11.1857});
    });

    test("rethrows what the API answered", () async {
      api.answer("NearbyStopPlaces", (_) => errorResponse("ServiceUnavailableError"));

      await expectLater(repo.nearbyStopPlaces("svc-1", 53.4301, 11.1857), throwsA(isA<ServiceUnavailableError>()));
    });
  });
}
