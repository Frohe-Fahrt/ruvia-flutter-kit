import "package:flutter_test/flutter_test.dart";
import "package:ruvia_kit/ruvia_kit.dart";

void main() {
  group("fromMap", () {
    test("reads the label and the position of an address", () {
      final place = RuviaPlace.fromMap({"label": "Bahnhofstraße 1, 19288 Ludwigslust", "latitude": 53.3268, "longitude": 11.4999});

      expect(place, const RuviaPlace(label: "Bahnhofstraße 1, 19288 Ludwigslust", latitude: 53.3268, longitude: 11.4999));
      expect(place.atStopPlace, isFalse);
    });

    test("reads whole degrees as doubles", () {
      final place = RuviaPlace.fromMap({"label": "Am Markt", "latitude": 53, "longitude": 11});

      expect(place.latitude, 53.0);
      expect(place.longitude, 11.0);
    });

    test("reads a trip place at a stop place, with its kind and the walk to it", () {
      final place = RuviaPlace.fromMap({
        "label": "Hagenow, Markt",
        "latitude": 53.4321,
        "longitude": 11.1877,
        "stopPlaceId": "sp-1",
        "stopPlaceKind": "VIRTUAL_STOP",
        "walkMetres": 280,
        "walkSeconds": 202,
      });

      expect(
        place,
        const RuviaPlace(
          label: "Hagenow, Markt",
          latitude: 53.4321,
          longitude: 11.1877,
          stopPlaceId: "sp-1",
          stopPlaceKind: StopPlaceKind.virtualStop,
          walkMetres: 280,
          walkSeconds: 202,
        ),
      );
      expect(place.atStopPlace, isTrue);
    });

    test("reads the town and what the label says after it, where the API names them apart", () {
      final place = RuviaPlace.fromMap({
        "label": "Parchim, Lindenstraße 3",
        "town": "Parchim",
        "withinTown": "Lindenstraße 3",
        "latitude": 53.42,
        "longitude": 11.84,
      });

      expect(place.town, "Parchim");
      expect(place.withinTown, "Lindenstraße 3");
    });

    test("reads no town where the API does not name it", () {
      final place = RuviaPlace.fromMap({"label": "Parchim, Lindenstraße 3", "latitude": 53.42, "longitude": 11.84});

      expect(place.town, isNull);
      expect(place.withinTown, isNull);
    });

    test("reads a trip place at an address, whose stop place fields are null", () {
      final place = RuviaPlace.fromMap({
        "label": "Parkstraße 7, Hagenow",
        "latitude": 53.43,
        "longitude": 11.19,
        "stopPlaceId": null,
        "stopPlaceKind": null,
        "walkMetres": null,
        "walkSeconds": null,
      });

      expect(place, const RuviaPlace(label: "Parkstraße 7, Hagenow", latitude: 53.43, longitude: 11.19));
    });
  });

  group("atStopPlace", () {
    test("is the place at the nearby stop place, with the walk to it", () {
      const nearby = NearbyStopPlace(
        stopPlace: StopPlace(id: "sp-1", name: "Hagenow, Markt", kind: StopPlaceKind.stop, latitude: 53.4321, longitude: 11.1877),
        walkMetres: 280,
        walkSeconds: 202,
      );

      expect(
        RuviaPlace.atStopPlace(nearby),
        const RuviaPlace(
          label: "Hagenow, Markt",
          latitude: 53.4321,
          longitude: 11.1877,
          stopPlaceId: "sp-1",
          stopPlaceKind: StopPlaceKind.stop,
          walkMetres: 280,
          walkSeconds: 202,
        ),
      );
    });
  });

  group("toJson", () {
    test("gives an address as the API's LocationInput and TripPlaceInput take it", () {
      const place = RuviaPlace(label: "Marktplatz, 19300 Grabow", latitude: 53.2797, longitude: 11.5647);

      expect(place.toJson(), {"label": "Marktplatz, 19300 Grabow", "latitude": 53.2797, "longitude": 11.5647});
    });

    test("gives a stop place with its id, and without its kind and walk, which the input does not take", () {
      const place = RuviaPlace(
        label: "Hagenow, Markt",
        latitude: 53.4321,
        longitude: 11.1877,
        stopPlaceId: "sp-1",
        stopPlaceKind: StopPlaceKind.stop,
        walkMetres: 280,
        walkSeconds: 202,
      );

      expect(place.toJson(), {"label": "Hagenow, Markt", "latitude": 53.4321, "longitude": 11.1877, "stopPlaceId": "sp-1"});
    });
  });

  group("copyWith", () {
    test("changes the town and what the label says after it", () {
      const place = RuviaPlace(label: "Parchim, Lindenstraße 3", latitude: 53.42, longitude: 11.84, town: "Parchim", withinTown: "Lindenstraße 3");

      expect(
        place.copyWith(town: "Lübz", withinTown: "Am Markt 1"),
        const RuviaPlace(label: "Parchim, Lindenstraße 3", latitude: 53.42, longitude: 11.84, town: "Lübz", withinTown: "Am Markt 1"),
      );
    });

    test("changes only what it is given", () {
      const place = RuviaPlace(label: "Hagenow, Markt", latitude: 53.4321, longitude: 11.1877, stopPlaceId: "sp-1", stopPlaceKind: StopPlaceKind.stop);

      expect(
        place.copyWith(label: "Hagenow, Markt (Rathaus)", walkMetres: 280, walkSeconds: 202),
        const RuviaPlace(
          label: "Hagenow, Markt (Rathaus)",
          latitude: 53.4321,
          longitude: 11.1877,
          stopPlaceId: "sp-1",
          stopPlaceKind: StopPlaceKind.stop,
          walkMetres: 280,
          walkSeconds: 202,
        ),
      );
    });
  });
}
