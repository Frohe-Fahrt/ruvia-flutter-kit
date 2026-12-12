import "package:flutter_test/flutter_test.dart";
import "package:maplibre_gl/maplibre_gl.dart";
import "package:ruvia_kit/presentation/components/map/ruvia_map_area.dart";
import "package:ruvia_kit/presentation/components/map/ruvia_map_geojson.dart";

void main() {
  group("areasFeatureCollection", () {
    test("puts each area into a feature with its type", () {
      final collection = areasFeatureCollection([
        const RuviaMapArea(geometry: {"type": "Polygon", "coordinates": []}),
        const RuviaMapArea(geometry: {"type": "MultiPolygon", "coordinates": []}, type: RuviaMapAreaType.faulty),
      ]);

      expect(collection, {
        "type": "FeatureCollection",
        "features": [
          {
            "type": "Feature",
            "properties": {"type": "regular"},
            "geometry": {"type": "Polygon", "coordinates": []},
          },
          {
            "type": "Feature",
            "properties": {"type": "faulty"},
            "geometry": {"type": "MultiPolygon", "coordinates": []},
          },
        ],
      });
    });
  });

  group("outlinesFeatureCollection", () {
    test("draws every ring of polygons and multipolygons as a line with its area's type", () {
      final collection = outlinesFeatureCollection([
        const RuviaMapArea(
          geometry: {
            "type": "Polygon",
            "coordinates": [
              [
                [12.0, 53.0],
                [12.5, 53.0],
                [12.5, 53.4],
                [12.0, 53.0],
              ],
              [
                [12.1, 53.1],
                [12.2, 53.1],
                [12.2, 53.2],
                [12.1, 53.1],
              ],
            ],
          },
        ),
        const RuviaMapArea(
          type: RuviaMapAreaType.faulty,
          geometry: {
            "type": "MultiPolygon",
            "coordinates": [
              [
                [
                  [11.98, 53.38],
                  [12.08, 53.44],
                  [12.08, 53.38],
                  [11.98, 53.44],
                  [11.98, 53.38],
                ],
              ],
            ],
          },
        ),
      ]);

      final features = collection["features"] as List;
      expect(features.map((feature) => feature["properties"]["type"]), ["regular", "regular", "faulty"]);
      expect(features.map((feature) => feature["geometry"]["type"]).toSet(), {"LineString"});
      expect(features[1]["geometry"]["coordinates"], [
        [12.1, 53.1],
        [12.2, 53.1],
        [12.2, 53.2],
        [12.1, 53.1],
      ]);
      expect(features[2]["geometry"]["coordinates"], hasLength(5));
    });

    test("skips geometries without rings", () {
      final collection = outlinesFeatureCollection([
        const RuviaMapArea(
          geometry: {
            "type": "Point",
            "coordinates": [12.0, 53.0],
          },
        ),
        const RuviaMapArea(geometry: {"type": "Polygon"}),
        const RuviaMapArea(
          geometry: {
            "type": "Polygon",
            "coordinates": ["x"],
          },
        ),
      ]);

      expect(collection["features"], isEmpty);
    });
  });

  group("pointsFeatureCollection", () {
    test("puts each point into a Point feature, longitude first", () {
      final collection = pointsFeatureCollection([const RuviaMapPoint(latitude: 53.1, longitude: 12.2)]);

      expect(collection["features"], [
        {
          "type": "Feature",
          "properties": <String, dynamic>{},
          "geometry": {
            "type": "Point",
            "coordinates": [12.2, 53.1],
          },
        },
      ]);
    });
  });

  group("markersFeatureCollection", () {
    test("puts each marker into a point with its type and, when it has one, its label", () {
      final collection = markersFeatureCollection([
        const RuviaMapMarker(latitude: 53.3268, longitude: 11.4999, type: RuviaMapMarkerType.pickUp),
        const RuviaMapMarker(latitude: 53.3000, longitude: 11.5300, type: RuviaMapMarkerType.vehicle, label: "LUP-RB 101"),
      ]);

      expect(collection, {
        "type": "FeatureCollection",
        "features": [
          {
            "type": "Feature",
            "properties": {"type": "pickUp"},
            "geometry": {
              "type": "Point",
              "coordinates": [11.4999, 53.3268],
            },
          },
          {
            "type": "Feature",
            "properties": {"type": "vehicle", "label": "LUP-RB 101"},
            "geometry": {
              "type": "Point",
              "coordinates": [11.5300, 53.3000],
            },
          },
        ],
      });
    });
  });

  group("boundsOf", () {
    test("is null without areas and points", () {
      expect(boundsOf([], []), isNull);
    });

    test("spans every position of a multipolygon, holes and integers included", () {
      final bounds = boundsOf([
        const RuviaMapArea(
          geometry: {
            "type": "MultiPolygon",
            "coordinates": [
              [
                [
                  [12, 53],
                  [12.5, 53],
                  [12.5, 53.4],
                  [12, 53],
                ],
              ],
              [
                [
                  [11.8, 52.9],
                  [12.1, 52.9],
                  [12.1, 53.0],
                  [11.8, 52.9],
                ],
              ],
            ],
          },
        ),
      ], []);

      expect(bounds!.southwest, const LatLng(52.9, 11.8));
      expect(bounds.northeast, const LatLng(53.4, 12.5));
    });

    test("takes the points in", () {
      final bounds = boundsOf(
        [
          const RuviaMapArea(
            geometry: {
              "type": "Polygon",
              "coordinates": [
                [
                  [12.0, 53.0],
                  [12.5, 53.0],
                  [12.5, 53.4],
                  [12.0, 53.0],
                ],
              ],
            },
          ),
        ],
        [const RuviaMapPoint(latitude: 53.6, longitude: 11.9)],
      );

      expect(bounds!.southwest, const LatLng(53.0, 11.9));
      expect(bounds.northeast, const LatLng(53.6, 12.5));
    });

    test("skips coordinates that are no positions", () {
      final bounds = boundsOf([
        const RuviaMapArea(
          geometry: {
            "type": "Polygon",
            "coordinates": [
              [
                [12.0, 53.0],
                ["x", 1],
                [12.4, 53.2],
              ],
            ],
          },
        ),
        const RuviaMapArea(geometry: {"type": "Polygon"}),
      ], []);

      expect(bounds!.southwest, const LatLng(53.0, 12.0));
      expect(bounds.northeast, const LatLng(53.2, 12.4));
    });
  });
}
