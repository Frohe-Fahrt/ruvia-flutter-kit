import "package:flutter_test/flutter_test.dart";
import "package:ruvia_kit/ruvia_kit.dart";

void main() {
  group("fromMap", () {
    test("reads the label and the position", () {
      final place = RuviaPlace.fromMap({"label": "Bahnhofstraße 1, 19288 Ludwigslust", "latitude": 53.3268, "longitude": 11.4999});

      expect(place, const RuviaPlace(label: "Bahnhofstraße 1, 19288 Ludwigslust", latitude: 53.3268, longitude: 11.4999));
    });

    test("reads whole degrees as doubles", () {
      final place = RuviaPlace.fromMap({"label": "Am Markt", "latitude": 53, "longitude": 11});

      expect(place.latitude, 53.0);
      expect(place.longitude, 11.0);
    });
  });

  group("toJson", () {
    test("gives the place as the API's LocationInput takes it", () {
      const place = RuviaPlace(label: "Marktplatz, 19300 Grabow", latitude: 53.2797, longitude: 11.5647);

      expect(place.toJson(), {"label": "Marktplatz, 19300 Grabow", "latitude": 53.2797, "longitude": 11.5647});
    });
  });

  group("copyWith", () {
    test("changes only what it is given", () {
      const place = RuviaPlace(label: "Marktplatz, 19300 Grabow", latitude: 53.2797, longitude: 11.5647);

      expect(place.copyWith(label: "Markt 1, 19300 Grabow"), const RuviaPlace(label: "Markt 1, 19300 Grabow", latitude: 53.2797, longitude: 11.5647));
    });
  });
}
