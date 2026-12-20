import "package:flutter_test/flutter_test.dart";
import "package:ruvia_kit/ruvia_kit.dart";

void main() {
  const pickUp = RuviaMapPoint(latitude: 53.4284, longitude: 11.8478);
  const dropOff = RuviaMapPoint(latitude: 53.45, longitude: 11.88);

  group("RuviaMapRoute.ofTrip", () {
    test("runs along the positions of the line string, each a longitude and a latitude", () {
      final route = RuviaMapRoute.ofTrip(
        pickUp: pickUp,
        dropOff: dropOff,
        lineString: const {
          "type": "LineString",
          "coordinates": [
            [11.8479, 53.4285],
            [11.8512, 53.4301],
            [11.88, 53.4499],
          ],
        },
      );

      expect(
        route,
        const RuviaMapRoute(
          path: [
            RuviaMapPoint(latitude: 53.4285, longitude: 11.8479),
            RuviaMapPoint(latitude: 53.4301, longitude: 11.8512),
            RuviaMapPoint(latitude: 53.4499, longitude: 11.88),
          ],
        ),
      );
      expect(route.type, RuviaMapRouteType.road);
    });

    test("takes whole numbers as positions and skips positions that are not two numbers", () {
      final route = RuviaMapRoute.ofTrip(
        pickUp: pickUp,
        dropOff: dropOff,
        lineString: const {
          "type": "LineString",
          "coordinates": [
            [11, 53],
            ["x", 53.4],
            [null, 53.4],
            [11.9, null],
            [11.9],
            "11.9,53.4",
            11.9,
            [12, 54],
          ],
        },
      );

      expect(route, const RuviaMapRoute(path: [RuviaMapPoint(latitude: 53, longitude: 11), RuviaMapPoint(latitude: 54, longitude: 12)]));
    });

    test("is the straight line from the pick-up to the drop-off without a line string", () {
      expect(RuviaMapRoute.ofTrip(pickUp: pickUp, dropOff: dropOff), const RuviaMapRoute(path: [pickUp, dropOff], type: RuviaMapRouteType.straight));
    });

    test("is the straight line when the line string has fewer than two positions", () {
      final route = RuviaMapRoute.ofTrip(
        pickUp: pickUp,
        dropOff: dropOff,
        lineString: const {
          "type": "LineString",
          "coordinates": [
            [11.8479, 53.4285],
            ["x", 53.4],
          ],
        },
      );

      expect(route, const RuviaMapRoute(path: [pickUp, dropOff], type: RuviaMapRouteType.straight));
    });

    test("is the straight line for a geometry that is no line string", () {
      final route = RuviaMapRoute.ofTrip(
        pickUp: pickUp,
        dropOff: dropOff,
        lineString: const {
          "type": "MultiPoint",
          "coordinates": [
            [11.8479, 53.4285],
            [11.88, 53.4499],
          ],
        },
      );

      expect(route, const RuviaMapRoute(path: [pickUp, dropOff], type: RuviaMapRouteType.straight));
    });

    test("is the straight line when the coordinates are no list", () {
      final route = RuviaMapRoute.ofTrip(pickUp: pickUp, dropOff: dropOff, lineString: const {"type": "LineString", "coordinates": "11.8,53.4"});

      expect(route, const RuviaMapRoute(path: [pickUp, dropOff], type: RuviaMapRouteType.straight));
    });
  });

  group("RuviaMapRoute", () {
    test("tells a road from a straight line along the same path", () {
      expect(const RuviaMapRoute(path: [pickUp, dropOff]), isNot(const RuviaMapRoute(path: [pickUp, dropOff], type: RuviaMapRouteType.straight)));
    });
  });

  group("RuviaMapMarker", () {
    test("tells apart markers that differ only in their id", () {
      const first = RuviaMapMarker(latitude: 53.30, longitude: 11.53, type: RuviaMapMarkerType.vehicleCalm, id: "shift-1");
      const second = RuviaMapMarker(latitude: 53.30, longitude: 11.53, type: RuviaMapMarkerType.vehicleCalm, id: "shift-2");

      expect(first, isNot(second));
      expect(first, const RuviaMapMarker(latitude: 53.30, longitude: 11.53, type: RuviaMapMarkerType.vehicleCalm, id: "shift-1"));
    });

    test("tells apart markers that differ only in their heading", () {
      const north = RuviaMapMarker(latitude: 53.30, longitude: 11.53, type: RuviaMapMarkerType.vehicleCalm, heading: 0);

      expect(north, isNot(const RuviaMapMarker(latitude: 53.30, longitude: 11.53, type: RuviaMapMarkerType.vehicleCalm, heading: 90)));
      expect(north, isNot(const RuviaMapMarker(latitude: 53.30, longitude: 11.53, type: RuviaMapMarkerType.vehicleCalm)));
    });
  });
}
