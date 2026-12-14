import "package:flutter_test/flutter_test.dart";
import "package:ruvia_kit/ruvia_kit.dart";

void main() {
  group("fromMap", () {
    test("reads the stop place and the walk to it", () {
      final nearby = NearbyStopPlace.fromMap({
        "stopPlace": {"id": "sp-1", "name": "Hagenow, Markt", "kind": "STOP", "nationalId": null, "latitude": 53.4321, "longitude": 11.1877},
        "walkMetres": 280,
        "walkSeconds": 202,
      });

      expect(
        nearby,
        const NearbyStopPlace(
          stopPlace: StopPlace(id: "sp-1", name: "Hagenow, Markt", kind: StopPlaceKind.stop, latitude: 53.4321, longitude: 11.1877),
          walkMetres: 280,
          walkSeconds: 202,
        ),
      );
    });
  });
}
