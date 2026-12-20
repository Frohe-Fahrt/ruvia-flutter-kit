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
        const RuviaMapArea(geometry: {"type": "Polygon", "coordinates": []}, type: RuviaMapAreaType.timed),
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
          {
            "type": "Feature",
            "properties": {"type": "timed"},
            "geometry": {"type": "Polygon", "coordinates": []},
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

  group("maskFeatureCollection", () {
    // The polygons of the one feature of the mask, each as its rings.
    List<List<List<dynamic>>> polygonsOf(Map<String, dynamic> collection) {
      final features = collection["features"] as List;
      expect(features, hasLength(1));
      expect(features.single["geometry"]["type"], "MultiPolygon");
      return [
        for (final polygon in features.single["geometry"]["coordinates"] as List) [for (final ring in polygon as List) ring as List],
      ];
    }

    // The corners of a ring, whatever corner it starts at; it must be closed.
    Set<(double, double)> cornersOf(List<dynamic> ring) {
      expect(ring.first, ring.last);
      return {for (final position in ring.skip(1)) (((position[0] as num) * 1e5).round() / 1e5, ((position[1] as num) * 1e5).round() / 1e5)};
    }

    // Twice the signed area of a ring: positive when it turns counterclockwise.
    double windingOf(List<dynamic> ring) {
      var sum = 0.0;
      for (var i = 0; i + 1 < ring.length; i++) {
        sum += (ring[i][0] as num) * (ring[i + 1][1] as num) - (ring[i + 1][0] as num) * (ring[i][1] as num);
      }
      return sum;
    }

    List<List<double>> square(double west, double south, double east, double north, {bool clockwise = false}) {
      final ring = [
        [west, south],
        [east, south],
        [east, north],
        [west, north],
        [west, south],
      ];
      return clockwise ? ring.reversed.toList() : ring;
    }

    Set<(double, double)> cornersOfSquare(double west, double south, double east, double north) => {(west, south), (east, south), (east, north), (west, north)};

    final world = {(-180.0, -85.0511), (180.0, -85.0511), (180.0, 85.0511), (-180.0, 85.0511)};

    test("has no feature without an area, so nothing is dimmed", () {
      expect(maskFeatureCollection(const []), {"type": "FeatureCollection", "features": <dynamic>[]});
    });

    test("cuts nothing out for a faulty area, and has no feature with only faulty areas", () {
      final faulty = RuviaMapArea(
        type: RuviaMapAreaType.faulty,
        geometry: {
          "type": "Polygon",
          "coordinates": [square(11.0, 53.0, 11.5, 53.5)],
        },
      );

      expect(maskFeatureCollection([faulty])["features"], isEmpty);
    });

    test("cuts out a timed area as a regular one, joined with the regular area it overlaps", () {
      final regular = RuviaMapArea(
        geometry: {
          "type": "Polygon",
          "coordinates": [square(11.1, 53.1, 11.6, 53.6)],
        },
      );
      final timed = RuviaMapArea(
        type: RuviaMapAreaType.timed,
        geometry: {
          "type": "Polygon",
          "coordinates": [square(11.4, 53.4, 11.9, 53.9)],
        },
      );

      expect(cornersOf(polygonsOf(maskFeatureCollection([timed])).single[1]), cornersOfSquare(11.4, 53.4, 11.9, 53.9));
      expect(cornersOf(polygonsOf(maskFeatureCollection([regular, timed])).single[1]), {
        (11.1, 53.1),
        (11.6, 53.1),
        (11.6, 53.4),
        (11.9, 53.4),
        (11.9, 53.9),
        (11.4, 53.9),
        (11.4, 53.6),
        (11.1, 53.6),
      });
    });

    test("covers the world with the area cut out, its hole wound against the world, whichever way the file winds it", () {
      for (final clockwise in [false, true]) {
        final area = RuviaMapArea(
          geometry: {
            "type": "Polygon",
            "coordinates": [square(11.1, 53.1, 11.6, 53.6, clockwise: clockwise)],
          },
        );

        final polygons = polygonsOf(maskFeatureCollection([area]));

        expect(polygons, hasLength(1));
        expect(polygons.single, hasLength(2));
        expect(cornersOf(polygons.single[0]), world);
        expect(cornersOf(polygons.single[1]), cornersOfSquare(11.1, 53.1, 11.6, 53.6));
        expect(windingOf(polygons.single[0]).sign, -windingOf(polygons.single[1]).sign);
      }
    });

    test("cuts out areas that overlap as one, along their joint outline", () {
      final areas = [
        RuviaMapArea(
          geometry: {
            "type": "Polygon",
            "coordinates": [square(11.1, 53.1, 11.6, 53.6)],
          },
        ),
        RuviaMapArea(
          geometry: {
            "type": "Polygon",
            "coordinates": [square(11.4, 53.4, 11.9, 53.9, clockwise: true)],
          },
        ),
      ];

      final polygons = polygonsOf(maskFeatureCollection(areas));

      expect(polygons.single, hasLength(2));
      expect(cornersOf(polygons.single[1]), {(11.1, 53.1), (11.6, 53.1), (11.6, 53.4), (11.9, 53.4), (11.9, 53.9), (11.4, 53.9), (11.4, 53.6), (11.1, 53.6)});
    });

    test("cuts out the same area twice as one", () {
      final area = RuviaMapArea(
        geometry: {
          "type": "Polygon",
          "coordinates": [square(11.1, 53.1, 11.6, 53.6)],
        },
      );

      final polygons = polygonsOf(maskFeatureCollection([area, area]));

      expect(polygons.single, hasLength(2));
      expect(cornersOf(polygons.single[1]), cornersOfSquare(11.1, 53.1, 11.6, 53.6));
    });

    test("cuts out areas apart from each other, and each polygon of a multipolygon, one by one", () {
      final areas = [
        RuviaMapArea(
          geometry: {
            "type": "MultiPolygon",
            "coordinates": [
              [square(11.0, 53.0, 11.2, 53.2)],
              [square(11.5, 53.0, 11.7, 53.2)],
            ],
          },
        ),
        RuviaMapArea(
          geometry: {
            "type": "Polygon",
            "coordinates": [square(12.0, 53.0, 12.2, 53.2)],
          },
        ),
      ];

      final polygons = polygonsOf(maskFeatureCollection(areas));

      expect(polygons.single, hasLength(4));
      expect({for (final hole in polygons.single.skip(1)) cornersOf(hole).first.$1}, {11.0, 11.5, 12.0});
    });

    test("dims the hole of an area again, also when the file winds the hole as its outer ring", () {
      final area = RuviaMapArea(
        geometry: {
          "type": "Polygon",
          "coordinates": [square(11.0, 53.0, 12.0, 54.0), square(11.4, 53.4, 11.6, 53.6)],
        },
      );

      final polygons = polygonsOf(maskFeatureCollection([area]));

      expect(polygons, hasLength(2));
      expect(cornersOf(polygons[0][1]), cornersOfSquare(11.0, 53.0, 12.0, 54.0));
      expect(polygons[1], hasLength(1));
      expect(cornersOf(polygons[1][0]), cornersOfSquare(11.4, 53.4, 11.6, 53.6));
    });

    test("skips positions that are not two numbers and rings of fewer than three positions", () {
      const area = RuviaMapArea(
        geometry: {
          "type": "MultiPolygon",
          "coordinates": [
            [
              [
                [11.1, 53.1],
                ["east", 53.1],
                [11.6, 53.1],
                [11.6, 53.6],
                [11.1],
                [11.1, 53.6],
                [11.1, 53.1],
              ],
            ],
            [
              [
                [12.0, 53.0],
                [12.1, 53.0],
              ],
            ],
            "no polygon",
          ],
        },
      );

      final polygons = polygonsOf(maskFeatureCollection([area]));

      expect(polygons.single, hasLength(2));
      expect(cornersOf(polygons.single[1]), cornersOfSquare(11.1, 53.1, 11.6, 53.6));
    });

    test("dims nothing for an area that encloses nothing, such as a ring of two positions", () {
      const line = RuviaMapArea(
        geometry: {
          "type": "Polygon",
          "coordinates": [
            [
              [12.0, 53.0],
              [12.1, 53.0],
            ],
          ],
        },
      );

      expect(maskFeatureCollection([line])["features"], isEmpty);
    });

    test("keeps positions to a hundred-thousandth of a degree, about a metre", () {
      const area = RuviaMapArea(
        geometry: {
          "type": "Polygon",
          "coordinates": [
            [
              [11.123456789, 53.1],
              [11.6, 53.1],
              [11.6, 53.6],
              [11.123456789, 53.1],
            ],
          ],
        },
      );

      final hole = polygonsOf(maskFeatureCollection([area])).single[1];

      expect(hole.map((position) => position[0]), contains(11.12346));
    });
  });

  group("areaLabelsFeatureCollection", () {
    test("writes each labelled area's label in its middle, and skips areas without a label or a polygon", () {
      final collection = areaLabelsFeatureCollection([
        const RuviaMapArea(geometry: _square, label: "Hagenow Stadt"),
        const RuviaMapArea(geometry: _square),
        const RuviaMapArea(geometry: {"type": "Polygon", "coordinates": []}, label: "Leer"),
      ]);

      expect(collection, {
        "type": "FeatureCollection",
        "features": [
          {
            "type": "Feature",
            "properties": {"label": "Hagenow Stadt"},
            "geometry": {
              "type": "Point",
              "coordinates": [11.5, 53.5],
            },
          },
        ],
      });
    });
  });

  group("labelPosition", () {
    test("is the centroid of the outer ring where it lies on the polygon, whichever way it winds", () {
      // The triangle winds clockwise. Its centroid, 53.2333 / 11.4, is neither the middle of
      // its box, 53.3 / 11.5, nor the middle of its stretch along that latitude, 11.4322.
      const triangle = {
        "type": "Polygon",
        "coordinates": [
          [
            [11.0, 53.0],
            [11.2, 53.6],
            [12.0, 53.1],
            [11.0, 53.0],
          ],
        ],
      };

      final position = labelPosition(triangle)!;

      expect(position.latitude, closeTo(159.7 / 3, 1e-9));
      expect(position.longitude, closeTo(11.4, 1e-9));
    });

    test("takes the largest polygon of a multipolygon, whatever its place, and leaves the holes out", () {
      const multiPolygon = {
        "type": "MultiPolygon",
        "coordinates": [
          [
            [
              [10.0, 52.0],
              [10.1, 52.0],
              [10.1, 52.1],
              [10.0, 52.1],
              [10.0, 52.0],
            ],
          ],
          [
            [
              [11.0, 53.0],
              [12.0, 53.0],
              [12.0, 54.0],
              [11.0, 54.0],
              [11.0, 53.0],
            ],
            [
              [11.1, 53.1],
              [11.4, 53.1],
              [11.4, 53.4],
              [11.1, 53.4],
              [11.1, 53.1],
            ],
          ],
        ],
      };

      final position = labelPosition(multiPolygon)!;

      expect(position.latitude, closeTo(53.5, 1e-9));
      expect(position.longitude, closeTo(11.5, 1e-9));
    });

    test("is in the middle of the widest stretch along the centroid's latitude when the centroid lies in a hole", () {
      // A zone around a town: the outer ring's centroid, 53.5 / 11.5, lies in the town, a
      // diamond whose corners lie on that line of latitude, at 11.2 and 11.6. A corner
      // counts once, so the stretches are 11.0 to 11.2 and 11.6 to 12.0.
      const ring = {
        "type": "Polygon",
        "coordinates": [
          [
            [11.0, 53.0],
            [12.0, 53.0],
            [12.0, 54.0],
            [11.0, 54.0],
            [11.0, 53.0],
          ],
          [
            [11.2, 53.5],
            [11.4, 53.3],
            [11.6, 53.5],
            [11.4, 53.7],
            [11.2, 53.5],
          ],
        ],
      };

      final position = labelPosition(ring)!;

      expect(position.latitude, closeTo(53.5, 1e-9));
      expect(position.longitude, closeTo(11.8, 1e-9));
    });

    test("is in the middle of the widest stretch along the centroid's latitude when the centroid lies outside a bent zone", () {
      // A U whose arms are 11.0 to 11.2 and 11.7 to 12.0 wide: its centroid, 53.4333 / 11.5333,
      // lies between the arms.
      const bent = {
        "type": "Polygon",
        "coordinates": [
          [
            [11.0, 53.0],
            [12.0, 53.0],
            [12.0, 54.0],
            [11.7, 54.0],
            [11.7, 53.2],
            [11.2, 53.2],
            [11.2, 54.0],
            [11.0, 54.0],
            [11.0, 53.0],
          ],
        ],
      };

      final position = labelPosition(bent)!;

      expect(position.latitude, closeTo(32.06 / 0.6, 1e-9));
      expect(position.longitude, closeTo(11.85, 1e-9));
    });

    test("takes the westernmost of equally wide stretches", () {
      const ring = {
        "type": "Polygon",
        "coordinates": [
          [
            [11.0, 53.0],
            [12.0, 53.0],
            [12.0, 54.0],
            [11.0, 54.0],
            [11.0, 53.0],
          ],
          [
            [11.25, 53.25],
            [11.75, 53.25],
            [11.75, 53.75],
            [11.25, 53.75],
            [11.25, 53.25],
          ],
        ],
      };

      final position = labelPosition(ring)!;

      expect(position.latitude, closeTo(53.5, 1e-9));
      expect(position.longitude, closeTo(11.125, 1e-9));
    });

    test("is the middle of the box of a ring that encloses nothing", () {
      const line = {
        "type": "Polygon",
        "coordinates": [
          [
            [11.0, 53.0],
            [12.0, 54.0],
            [11.0, 53.0],
          ],
        ],
      };

      expect(labelPosition(line), const LatLng(53.5, 11.5));
    });

    test("skips a polygon without rings and a ring without positions", () {
      const multiPolygon = {
        "type": "MultiPolygon",
        "coordinates": [
          [],
          [
            [
              ["a", "b"],
            ],
          ],
          [
            [
              [11.0, 53.0],
              [12.0, 53.0],
              [12.0, 54.0],
              [11.0, 54.0],
              [11.0, 53.0],
            ],
          ],
        ],
      };

      final position = labelPosition(multiPolygon)!;

      expect(position.latitude, closeTo(53.5, 1e-9));
      expect(position.longitude, closeTo(11.5, 1e-9));
    });

    test("is null for a polygon whose rings have no positions", () {
      expect(
        labelPosition(const {
          "type": "Polygon",
          "coordinates": [
            [
              ["a", "b"],
            ],
          ],
        }),
        isNull,
      );
    });

    test("is null for a geometry without a polygon", () {
      expect(
        labelPosition(const {
          "type": "Point",
          "coordinates": [11.0, 53.0],
        }),
        isNull,
      );
      expect(labelPosition(const {"type": "MultiPolygon", "coordinates": []}), isNull);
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
    test("puts each marker into a point with its type, its place in the list and, when it has one, its label", () {
      final collection = markersFeatureCollection([
        const RuviaMapMarker(latitude: 53.3268, longitude: 11.4999, type: RuviaMapMarkerType.pickUp),
        const RuviaMapMarker(latitude: 53.3000, longitude: 11.5300, type: RuviaMapMarkerType.vehicle, label: "LUP-RB 101"),
      ]);

      expect(collection, {
        "type": "FeatureCollection",
        "features": [
          {
            "type": "Feature",
            "properties": {"type": "pickUp", "order": 0},
            "geometry": {
              "type": "Point",
              "coordinates": [11.4999, 53.3268],
            },
          },
          {
            "type": "Feature",
            "properties": {"type": "vehicle", "order": 1, "label": "LUP-RB 101"},
            "geometry": {
              "type": "Point",
              "coordinates": [11.5300, 53.3000],
            },
          },
        ],
      });
    });
    test("gives a marker with an id that id as the feature's, and marks it tappable", () {
      final collection = markersFeatureCollection([
        const RuviaMapMarker(latitude: 53.3000, longitude: 11.5300, type: RuviaMapMarkerType.vehicleCalm, label: "LUP-RB 101", id: "shift-1"),
      ]);

      expect(collection["features"], [
        {
          "type": "Feature",
          "id": "shift-1",
          "properties": {"type": "vehicleCalm", "order": 0, "label": "LUP-RB 101", "tappable": true},
          "geometry": {
            "type": "Point",
            "coordinates": [11.5300, 53.3000],
          },
        },
      ]);
    });

    test("gives a marker with a heading that heading as a property", () {
      final collection = markersFeatureCollection([
        const RuviaMapMarker(latitude: 53.3000, longitude: 11.5300, type: RuviaMapMarkerType.vehicleWarning, heading: 271.5),
      ]);

      expect((collection["features"] as List).single["properties"], {"type": "vehicleWarning", "order": 0, "heading": 271.5});
    });
  });

  group("routesFeatureCollection", () {
    test("puts each route into a line string of its path with its type, and leaves out a route of fewer than two positions", () {
      final collection = routesFeatureCollection([
        const RuviaMapRoute(
          path: [
            RuviaMapPoint(latitude: 53.4284, longitude: 11.8478),
            RuviaMapPoint(latitude: 53.4301, longitude: 11.8512),
            RuviaMapPoint(latitude: 53.45, longitude: 11.88),
          ],
        ),
        const RuviaMapRoute(path: [RuviaMapPoint(latitude: 53.3, longitude: 11.5)]),
        const RuviaMapRoute(
          path: [RuviaMapPoint(latitude: 53.3292, longitude: 11.4973), RuviaMapPoint(latitude: 53.2797, longitude: 11.5647)],
          type: RuviaMapRouteType.straight,
        ),
      ]);

      expect(collection, {
        "type": "FeatureCollection",
        "features": [
          {
            "type": "Feature",
            "properties": {"type": "road"},
            "geometry": {
              "type": "LineString",
              "coordinates": [
                [11.8478, 53.4284],
                [11.8512, 53.4301],
                [11.88, 53.45],
              ],
            },
          },
          {
            "type": "Feature",
            "properties": {"type": "straight"},
            "geometry": {
              "type": "LineString",
              "coordinates": [
                [11.4973, 53.3292],
                [11.5647, 53.2797],
              ],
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

    test("takes in every position of the routes' paths, beyond the markers at their ends", () {
      final bounds = boundsOf(
        [],
        [],
        markers: const [
          RuviaMapMarker(latitude: 53.3292, longitude: 11.4973, type: RuviaMapMarkerType.pickUp),
          RuviaMapMarker(latitude: 53.4256, longitude: 11.8486, type: RuviaMapMarkerType.dropOff),
        ],
        routes: const [
          RuviaMapRoute(
            path: [
              RuviaMapPoint(latitude: 53.3292, longitude: 11.4973),
              RuviaMapPoint(latitude: 53.2900, longitude: 11.6200),
              RuviaMapPoint(latitude: 53.4400, longitude: 11.8600),
              RuviaMapPoint(latitude: 53.4256, longitude: 11.8486),
            ],
          ),
        ],
      );

      expect(bounds!.southwest, const LatLng(53.29, 11.4973));
      expect(bounds.northeast, const LatLng(53.44, 11.86));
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

const Map<String, dynamic> _square = {
  "type": "Polygon",
  "coordinates": [
    [
      [11.0, 53.0],
      [12.0, 53.0],
      [12.0, 54.0],
      [11.0, 54.0],
      [11.0, 53.0],
    ],
  ],
};
