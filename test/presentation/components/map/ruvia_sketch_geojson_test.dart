import "package:flutter_test/flutter_test.dart";
import "package:ruvia_kit/logic/models/ruvia_area_sketch.dart";
import "package:ruvia_kit/presentation/components/map/ruvia_map_area.dart";
import "package:ruvia_kit/presentation/components/map/ruvia_sketch_geojson.dart";

const _a = RuviaMapPoint(latitude: 53.30, longitude: 11.40);
const _b = RuviaMapPoint(latitude: 53.30, longitude: 11.60);
const _c = RuviaMapPoint(latitude: 53.40, longitude: 11.60);
const _d = RuviaMapPoint(latitude: 53.40, longitude: 11.40);

// A closed triangle a-b-c, then the line d-a being drawn.
const _sketch = RuviaAreaSketch(
  parts: [
    RuviaSketchPart(points: [_a, _b, _c], closed: true),
    RuviaSketchPart(points: [_d, _a]),
  ],
);

List<dynamic> _features(Map<String, dynamic> collection) => collection["features"] as List<dynamic>;

void main() {
  group("sketchAreasFeatureCollection", () {
    test("puts each closed surface into a Polygon whose ring ends where it starts", () {
      expect(sketchAreasFeatureCollection(_sketch), {
        "type": "FeatureCollection",
        "features": [
          {
            "type": "Feature",
            "properties": {"type": "regular"},
            "geometry": {
              "type": "Polygon",
              "coordinates": [
                [
                  [11.40, 53.30],
                  [11.60, 53.30],
                  [11.60, 53.40],
                  [11.40, 53.30],
                ],
              ],
            },
          },
        ],
      });
    });

    test("marks the surfaces faulty when the sketch has a problem", () {
      expect(_features(sketchAreasFeatureCollection(_sketch, faulty: true)).single["properties"], {"type": "faulty"});
    });
  });

  group("sketchLinesFeatureCollection", () {
    test("draws each surface's ring and the line being drawn", () {
      final features = _features(sketchLinesFeatureCollection(_sketch));

      expect(features.map((feature) => feature["properties"]), [
        {"type": "regular", "kind": "line"},
        {"type": "regular", "kind": "line"},
      ]);
      expect(features.map((feature) => feature["geometry"]), [
        {
          "type": "LineString",
          "coordinates": [
            [11.40, 53.30],
            [11.60, 53.30],
            [11.60, 53.40],
            [11.40, 53.30],
          ],
        },
        {
          "type": "LineString",
          "coordinates": [
            [11.40, 53.40],
            [11.40, 53.30],
          ],
        },
      ]);
    });

    test("leaves out a line of one point", () {
      final features = _features(sketchLinesFeatureCollection(const RuviaAreaSketch().addPoint(_a)));

      expect(features, isEmpty);
    });

    test("adds a line from the last point being drawn to the pointer", () {
      final features = _features(sketchLinesFeatureCollection(const RuviaAreaSketch().addPoint(_a), cursor: _c));

      expect(features.single, {
        "type": "Feature",
        "properties": {"type": "regular", "kind": "cursor"},
        "geometry": {
          "type": "LineString",
          "coordinates": [
            [11.40, 53.30],
            [11.60, 53.40],
          ],
        },
      });
    });

    test("draws no line to the pointer while nothing is being drawn", () {
      final closed = const RuviaAreaSketch(
        parts: [
          RuviaSketchPart(points: [_a, _b, _c], closed: true),
        ],
      );

      expect(_features(sketchLinesFeatureCollection(closed, cursor: _d)).map((feature) => feature["properties"]["kind"]), ["line"]);
    });

    test("marks the lines faulty when the sketch has a problem", () {
      final features = _features(sketchLinesFeatureCollection(_sketch, faulty: true, cursor: _b));

      expect(features.map((feature) => feature["properties"]["type"]), ["faulty", "faulty", "faulty"]);
    });
  });

  group("sketchHandlesFeatureCollection", () {
    test("puts a handle on each point and in the middle of each side, each with an id to read back", () {
      final features = _features(sketchHandlesFeatureCollection(_sketch));

      expect(features.map((feature) => feature["id"]), ["m:0:0", "m:0:1", "m:0:2", "v:0:0", "v:0:1", "v:0:2", "m:1:0", "v:1:0", "v:1:1"]);
      expect(features.map((feature) => feature["properties"]["draggable"]), everyElement(isTrue));
    });

    test("puts the middle of a side halfway between its points, the closing side too", () {
      final features = _features(sketchHandlesFeatureCollection(_sketch));

      expect(features[0]["geometry"], {
        "type": "Point",
        "coordinates": [11.50, 53.30],
      });
      expect((features[2]["geometry"]["coordinates"] as List)[0], closeTo(11.50, 1e-9));
      expect((features[2]["geometry"]["coordinates"] as List)[1], closeTo(53.35, 1e-9));
      expect(features[4]["geometry"], {
        "type": "Point",
        "coordinates": [11.60, 53.30],
      });
    });

    test("names the first point of the line being drawn as its start, and the selected point", () {
      final features = _features(sketchHandlesFeatureCollection(_sketch, selected: const RuviaSketchVertex(part: 0, index: 1)));
      final kinds = {for (final feature in features) feature["id"]: feature["properties"]["kind"]};

      expect(kinds, {
        "m:0:0": "midpoint",
        "m:0:1": "midpoint",
        "m:0:2": "midpoint",
        "v:0:0": "vertex",
        "v:0:1": "selected",
        "v:0:2": "vertex",
        "m:1:0": "midpoint",
        "v:1:0": "start",
        "v:1:1": "vertex",
      });
    });
  });

  group("sketchHandleOf", () {
    test("reads back a point and the middle of a side", () {
      expect(sketchHandleOf("v:1:2"), (vertex: const RuviaSketchVertex(part: 1, index: 2), midpoint: false));
      expect(sketchHandleOf("m:0:3"), (vertex: const RuviaSketchVertex(part: 0, index: 3), midpoint: true));
    });

    test("is null for any other id", () {
      expect(sketchHandleOf("x:1:2"), isNull);
      expect(sketchHandleOf("v:1"), isNull);
      expect(sketchHandleOf("v:a:2"), isNull);
      expect(sketchHandleOf("v:1:2:3"), isNull);
      expect(sketchHandleOf(""), isNull);
    });
  });

  group("sketchPoints", () {
    test("lists every point of every part", () {
      expect(sketchPoints(_sketch), [_a, _b, _c, _d, _a]);
    });
  });
}
