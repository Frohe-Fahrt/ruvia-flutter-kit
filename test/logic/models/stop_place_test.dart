import "package:flutter_test/flutter_test.dart";
import "package:ruvia_kit/ruvia_kit.dart";

void main() {
  group("fromMap", () {
    test("reads every field of a stop with a DHID", () {
      final stopPlace = StopPlace.fromMap({
        "id": "sp-1",
        "name": "Hagenow, Markt",
        "kind": "STOP",
        "nationalId": "de:13076:3120",
        "latitude": 53.4321,
        "longitude": 11.1877,
      });

      expect(
        stopPlace,
        const StopPlace(id: "sp-1", name: "Hagenow, Markt", kind: StopPlaceKind.stop, nationalId: "de:13076:3120", latitude: 53.4321, longitude: 11.1877),
      );
    });

    test("reads a connection hub with its minutes to change", () {
      final stopPlace = StopPlace.fromMap({
        "id": "sp-3",
        "name": "Ludwigslust, Bahnhof",
        "kind": "STOP",
        "nationalId": "de:13076:3120",
        "latitude": 53.329,
        "longitude": 11.497,
        "connectionBufferMinutes": 5,
      });

      expect(stopPlace.connectionBufferMinutes, 5);
      expect(stopPlace.isConnectionHub, isTrue);
    });

    test("reads a stop place at a railway station, as the portal asks for it", () {
      final stopPlace = StopPlace.fromMap({
        "id": "sp-3",
        "name": "Ludwigslust, Bahnhof",
        "kind": "STOP",
        "latitude": 53.329,
        "longitude": 11.497,
        "connectionBufferMinutes": 10,
        "trainStation": {"evaNumber": "8010216", "name": "Ludwigslust"},
      });

      expect(stopPlace.trainStation, const TrainStation(evaNumber: "8010216", name: "Ludwigslust"));
    });

    test("reads no railway station when the stop place carries none, or the query does not ask", () {
      final asked = StopPlace.fromMap({"id": "sp-4", "name": "Goldberg, Markt", "kind": "STOP", "latitude": 53.59, "longitude": 12.09, "trainStation": null});
      final notAsked = StopPlace.fromMap({"id": "sp-4", "name": "Goldberg, Markt", "kind": "STOP", "latitude": 53.59, "longitude": 12.09});

      expect(asked.trainStation, isNull);
      expect(notAsked.trainStation, isNull);
    });

    test("reads a virtual stop without a DHID, at whole degrees", () {
      final stopPlace = StopPlace.fromMap({
        "id": "sp-2",
        "name": "Lange Straße/Ecke Kirchstraße",
        "kind": "VIRTUAL_STOP",
        "nationalId": null,
        "latitude": 53,
        "longitude": 11,
      });

      expect(stopPlace.kind, StopPlaceKind.virtualStop);
      expect(stopPlace.nationalId, isNull);
      expect(stopPlace.latitude, 53.0);
      expect(stopPlace.longitude, 11.0);
      expect(stopPlace.connectionBufferMinutes, isNull);
      expect(stopPlace.isConnectionHub, isFalse);
    });
  });
}
