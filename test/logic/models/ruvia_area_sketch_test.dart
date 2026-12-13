import "package:flutter_test/flutter_test.dart";
import "package:ruvia_kit/logic/models/ruvia_area_sketch.dart";
import "package:ruvia_kit/presentation/components/map/ruvia_map_area.dart";

RuviaMapPoint _p(double longitude, double latitude) => RuviaMapPoint(latitude: latitude, longitude: longitude);

RuviaAreaSketch _drawn(List<RuviaMapPoint> points) => points.fold(const RuviaAreaSketch(), (sketch, point) => sketch.addPoint(point));

const _a = RuviaMapPoint(latitude: 53.30, longitude: 11.40);
const _b = RuviaMapPoint(latitude: 53.30, longitude: 11.60);
const _c = RuviaMapPoint(latitude: 53.40, longitude: 11.60);
const _d = RuviaMapPoint(latitude: 53.40, longitude: 11.40);

void main() {
  group("addPoint", () {
    test("starts a line with the first point and adds the next ones to its end", () {
      final sketch = _drawn([_a, _b]);

      expect(sketch.parts, [
        const RuviaSketchPart(points: [_a, _b]),
      ]);
      expect(sketch.isDrawing, isTrue);
      expect(sketch.isComplete, isFalse);
    });

    test("starts a second line once the first is closed", () {
      final sketch = _drawn([_a, _b, _c]).close().addPoint(_d);

      expect(sketch.parts, [
        const RuviaSketchPart(points: [_a, _b, _c], closed: true),
        const RuviaSketchPart(points: [_d]),
      ]);
      expect(sketch.closedPartCount, 1);
      expect(sketch.pointCount, 4);
    });
  });

  group("close", () {
    test("closes a line of three points into a surface", () {
      final sketch = _drawn([_a, _b, _c]);

      expect(sketch.canClose, isTrue);
      expect(sketch.close().parts.single.closed, isTrue);
      expect(sketch.close().isComplete, isTrue);
    });

    test("leaves a line of two points open", () {
      final sketch = _drawn([_a, _b]);

      expect(sketch.canClose, isFalse);
      expect(sketch.close(), sketch);
    });

    test("does nothing when no line is being drawn", () {
      final sketch = _drawn([_a, _b, _c]).close();

      expect(sketch.canClose, isFalse);
      expect(sketch.close(), sketch);
      expect(const RuviaAreaSketch().close(), const RuviaAreaSketch());
    });
  });

  group("isStartOfDrawing", () {
    test("is true for the first point of the line being drawn only", () {
      final sketch = _drawn([_a, _b, _c]).close().addPoint(_d).addPoint(_a);

      expect(sketch.isStartOfDrawing(const RuviaSketchVertex(part: 1, index: 0)), isTrue);
      expect(sketch.isStartOfDrawing(const RuviaSketchVertex(part: 1, index: 1)), isFalse);
      expect(sketch.isStartOfDrawing(const RuviaSketchVertex(part: 0, index: 0)), isFalse);
      expect(sketch.addPoint(_b).close().isStartOfDrawing(const RuviaSketchVertex(part: 1, index: 0)), isFalse);
    });
  });

  group("removeLastPoint", () {
    test("takes back the last point of the line being drawn", () {
      expect(_drawn([_a, _b, _c]).removeLastPoint(), _drawn([_a, _b]));
    });

    test("drops the line with its only point", () {
      final sketch = _drawn([_a, _b, _c]).close().addPoint(_d);

      expect(sketch.removeLastPoint(), _drawn([_a, _b, _c]).close());
    });

    test("leaves closed surfaces as they are", () {
      final sketch = _drawn([_a, _b, _c, _d]).close();

      expect(sketch.removeLastPoint(), sketch);
    });
  });

  group("movePoint", () {
    test("puts the point at its new place", () {
      final sketch = _drawn([_a, _b, _c]).close().movePoint(const RuviaSketchVertex(part: 0, index: 1), _d);

      expect(sketch.parts.single.points, [_a, _d, _c]);
      expect(sketch.parts.single.closed, isTrue);
    });

    test("ignores a point that is not there", () {
      final sketch = _drawn([_a, _b, _c]);

      expect(sketch.movePoint(const RuviaSketchVertex(part: 0, index: 3), _d), sketch);
      expect(sketch.movePoint(const RuviaSketchVertex(part: 1, index: 0), _d), sketch);
      expect(sketch.movePoint(const RuviaSketchVertex(part: 0, index: -1), _d), sketch);
      expect(sketch.movePoint(const RuviaSketchVertex(part: -1, index: 0), _d), sketch);
    });
  });

  group("insertPoint", () {
    test("puts the point right after the given one", () {
      final sketch = _drawn([_a, _b, _c]).close().insertPoint(const RuviaSketchVertex(part: 0, index: 0), _d);

      expect(sketch.parts.single.points, [_a, _d, _b, _c]);
    });

    test("puts the point on the closing side after the last one", () {
      final sketch = _drawn([_a, _b, _c]).close().insertPoint(const RuviaSketchVertex(part: 0, index: 2), _d);

      expect(sketch.parts.single.points, [_a, _b, _c, _d]);
    });

    test("ignores a point that is not there", () {
      final sketch = _drawn([_a, _b, _c]).close();

      expect(sketch.insertPoint(const RuviaSketchVertex(part: 0, index: 3), _d), sketch);
    });
  });

  group("removePoint", () {
    test("takes a point out of a surface of four", () {
      final sketch = _drawn([_a, _b, _c, _d]).close();

      expect(sketch.canRemovePoint(const RuviaSketchVertex(part: 0, index: 1)), isTrue);
      expect(sketch.removePoint(const RuviaSketchVertex(part: 0, index: 1)).parts.single, const RuviaSketchPart(points: [_a, _c, _d], closed: true));
    });

    test("keeps a surface at three points", () {
      final sketch = _drawn([_a, _b, _c]).close();

      expect(sketch.canRemovePoint(const RuviaSketchVertex(part: 0, index: 1)), isFalse);
      expect(sketch.removePoint(const RuviaSketchVertex(part: 0, index: 1)), sketch);
    });

    test("takes any point out of the line being drawn, and the line with its last", () {
      final sketch = _drawn([_a, _b]);

      expect(sketch.removePoint(const RuviaSketchVertex(part: 0, index: 0)), _drawn([_b]));
      expect(_drawn([_b]).removePoint(const RuviaSketchVertex(part: 0, index: 0)), const RuviaAreaSketch());
    });

    test("ignores a point that is not there", () {
      final sketch = _drawn([_a, _b, _c, _d]).close();

      expect(sketch.canRemovePoint(const RuviaSketchVertex(part: 0, index: 4)), isFalse);
      expect(sketch.removePoint(const RuviaSketchVertex(part: 2, index: 0)), sketch);
    });
  });

  group("removePart", () {
    test("takes the surface out, with its points", () {
      final sketch = _drawn([_a, _b, _c]).close().addPoint(_d).addPoint(_a).addPoint(_b).close();

      expect(sketch.removePart(0).parts, [
        const RuviaSketchPart(points: [_d, _a, _b], closed: true),
      ]);
      expect(sketch.removePart(2), sketch);
      expect(sketch.removePart(-1), sketch);
    });
  });

  group("toGeometry", () {
    test("is a MultiPolygon of the closed surfaces, each ring ending where it starts", () {
      final sketch = _drawn([_a, _b, _c]).close().addPoint(_d).addPoint(_a);

      expect(sketch.toGeometry(), {
        "type": "MultiPolygon",
        "coordinates": [
          [
            [
              [11.40, 53.30],
              [11.60, 53.30],
              [11.60, 53.40],
              [11.40, 53.30],
            ],
          ],
        ],
      });
    });

    test("is null with no closed surface", () {
      expect(const RuviaAreaSketch().toGeometry(), isNull);
      expect(_drawn([_a, _b, _c]).toGeometry(), isNull);
    });
  });

  group("fromGeometry", () {
    test("reads a Polygon into one closed surface, without the repeated last position", () {
      final sketch = RuviaAreaSketch.fromGeometry({
        "type": "Polygon",
        "coordinates": [
          [
            [11.40, 53.30],
            [11.60, 53.30],
            [11.60, 53.40],
            [11.40, 53.30],
          ],
        ],
      });

      expect(sketch, _drawn([_a, _b, _c]).close());
    });

    test("reads a MultiPolygon into a surface for each polygon, and gives it back as it was", () {
      final geometry = {
        "type": "MultiPolygon",
        "coordinates": [
          [
            [
              [11.40, 53.30],
              [11.60, 53.30],
              [11.60, 53.40],
              [11.40, 53.30],
            ],
          ],
          [
            [
              [12.40, 53.30],
              [12.60, 53.30],
              [12.60, 53.40],
              [12.40, 53.40],
              [12.40, 53.30],
            ],
          ],
        ],
      };
      final sketch = RuviaAreaSketch.fromGeometry(geometry)!;

      expect(sketch.closedPartCount, 2);
      expect(sketch.parts.last.points, [_p(12.40, 53.30), _p(12.60, 53.30), _p(12.60, 53.40), _p(12.40, 53.40)]);
      expect(sketch.toGeometry(), geometry);
    });

    test("is null for a polygon with a hole", () {
      final ring = [
        [11.40, 53.30],
        [11.60, 53.30],
        [11.60, 53.40],
        [11.40, 53.30],
      ];

      expect(
        RuviaAreaSketch.fromGeometry({
          "type": "Polygon",
          "coordinates": [ring, ring],
        }),
        isNull,
      );
    });

    test("is null for more points than it may hold", () {
      final geometry = {
        "type": "Polygon",
        "coordinates": [
          [
            [11.40, 53.30],
            [11.60, 53.30],
            [11.60, 53.40],
            [11.40, 53.40],
            [11.40, 53.30],
          ],
        ],
      };

      expect(RuviaAreaSketch.fromGeometry(geometry, maxPoints: 4), isNotNull);
      expect(RuviaAreaSketch.fromGeometry(geometry, maxPoints: 3), isNull);
    });

    test("keeps every position of a ring that does not repeat its first", () {
      final sketch = RuviaAreaSketch.fromGeometry({
        "type": "Polygon",
        "coordinates": [
          [
            [11.40, 53.30],
            [11.60, 53.30],
            [11.60, 53.40],
          ],
        ],
      });

      expect(sketch, _drawn([_a, _b, _c]).close());
    });

    test("is null for another kind, a short ring or a position that is not two numbers", () {
      final triangle = [
        [
          [11.40, 53.30],
          [11.60, 53.30],
          [11.60, 53.40],
          [11.40, 53.30],
        ],
      ];

      expect(
        RuviaAreaSketch.fromGeometry({
          "type": "Point",
          "coordinates": [11.4, 53.3],
        }),
        isNull,
      );
      expect(RuviaAreaSketch.fromGeometry({"type": "LineString", "coordinates": triangle}), isNull);
      expect(RuviaAreaSketch.fromGeometry({"type": "MultiPolygon", "coordinates": []}), isNull);
      expect(RuviaAreaSketch.fromGeometry({"type": "MultiPolygon", "coordinates": "none"}), isNull);
      expect(RuviaAreaSketch.fromGeometry({"type": "Polygon"}), isNull);
      expect(
        RuviaAreaSketch.fromGeometry({
          "type": "Polygon",
          "coordinates": [<dynamic>[]],
        }),
        isNull,
      );
      expect(
        RuviaAreaSketch.fromGeometry({
          "type": "Polygon",
          "coordinates": [
            [
              [11.40, 53.30],
              [11.60, 53.30],
              [11.40, 53.30],
            ],
          ],
        }),
        isNull,
      );
      expect(
        RuviaAreaSketch.fromGeometry({
          "type": "Polygon",
          "coordinates": [
            [
              [11.40, 53.30],
              ["11.60", 53.30],
              [11.60, 53.40],
              [11.40, 53.30],
            ],
          ],
        }),
        isNull,
      );
    });
  });
}
