import "dart:async";

import "package:flutter/material.dart";
import "package:flutter_test/flutter_test.dart";
import "package:maplibre_gl/maplibre_gl.dart";
import "package:ruvia_kit/presentation/components/map/ruvia_map_attribution.dart";
import "package:ruvia_kit/presentation/components/map/ruvia_map_geojson.dart";
import "package:ruvia_kit/presentation/components/map/ruvia_sketch_geojson.dart";
import "package:ruvia_kit/ruvia_kit.dart";
import "package:ruvia_kit/testing.dart";

import "../../../helpers/recording_map_platform.dart";
import "../../../helpers/screen_test_harness.dart";

const _a = RuviaMapPoint(latitude: 53.30, longitude: 11.40);
const _b = RuviaMapPoint(latitude: 53.30, longitude: 11.60);
const _c = RuviaMapPoint(latitude: 53.40, longitude: 11.60);
const _d = RuviaMapPoint(latitude: 53.40, longitude: 11.40);

const _triangle = RuviaAreaSketch(
  parts: [
    RuviaSketchPart(points: [_a, _b, _c], closed: true),
  ],
);

// A point as the log writes it: MapLibre's LatLng wraps the longitude, which leaves a
// trace of rounding.
String _at(RuviaMapPoint point) => "${point.longitude.toStringAsFixed(3)},${point.latitude.toStringAsFixed(3)}";

/// What the map told its caller, in order.
class _Calls {
  final List<String> log = [];

  void tap(RuviaMapPoint point) => log.add("map ${_at(point)}");
  void vertex(RuviaSketchVertex vertex) => log.add("vertex ${vertex.part}:${vertex.index}");
  void moved(RuviaSketchVertex vertex, RuviaMapPoint point) => log.add("moved ${vertex.part}:${vertex.index} ${_at(point)}");
  void midpoint(RuviaSketchVertex after, RuviaMapPoint point) => log.add("midpoint ${after.part}:${after.index} ${_at(point)}");
}

void main() {
  Widget sized(Widget child) => SizedBox(width: 400, height: 300, child: child);

  RuviaAreaSketchMap sketchMap(
    _Calls calls, {
    RuviaAreaSketch sketch = const RuviaAreaSketch(),
    RuviaSketchVertex? selected,
    List<RuviaMapArea> guides = const [],
    List<RuviaMapPoint> problems = const [],
    bool faulty = false,
    RuviaMapPoint? focus,
  }) {
    return RuviaAreaSketchMap(
      sketch: sketch,
      selected: selected,
      guides: guides,
      problems: problems,
      faulty: faulty,
      focus: focus,
      onMapTap: calls.tap,
      onVertexTap: calls.vertex,
      onVertexMoved: calls.moved,
      onMidpointTap: calls.midpoint,
    );
  }

  group("RuviaAreaSketchMap", () {
    setUp(() => addTearDown(useMapPlaceholder()));

    testWidgets("draws OpenFreeMap's Positron in the light theme", (tester) async {
      await pumpComponent(tester, sized(sketchMap(_Calls())));

      expect(tester.widget<MapLibreMap>(find.byType(MapLibreMap)).styleString, RuviaAreaMap.lightStyle);
    });

    testWidgets("draws OpenFreeMap's Fiord in the dark theme", (tester) async {
      await pumpComponent(tester, sized(sketchMap(_Calls())), theme: darkThemeData);

      expect(tester.widget<MapLibreMap>(find.byType(MapLibreMap)).styleString, RuviaAreaMap.darkStyle);
    });

    testWidgets("zooms with the wheel, but not with a double click, which sets two points", (tester) async {
      await pumpComponent(tester, sized(sketchMap(_Calls())));

      final map = tester.widget<MapLibreMap>(find.byType(MapLibreMap));
      expect(map.zoomGesturesEnabled, isTrue);
      expect(map.doubleClickZoomEnabled, isFalse);
      expect(map.rotateGesturesEnabled, isFalse);
      expect(map.tiltGesturesEnabled, isFalse);
      expect(map.dragEnabled, isTrue);
      expect(map.initialCameraPosition, const CameraPosition(target: LatLng(51.16, 10.45), zoom: 5));
    });

    testWidgets("takes no stop of Tab itself in a browser, where an element of the page would get one: its buttons are the stops", (tester) async {
      await pumpComponent(tester, sized(sketchMap(_Calls())));

      expect(
        find.ancestor(of: find.byType(MapLibreMap), matching: find.byWidgetPredicate((widget) => widget is ExcludeFocus && widget.excluding)),
        findsOneWidget,
      );
      expect(find.ancestor(of: find.byTooltip("Vergrößern"), matching: find.byType(ExcludeFocus)), findsNothing);
    });

    testWidgets("has zoom buttons named in German", (tester) async {
      await pumpComponent(tester, sized(sketchMap(_Calls())));

      expect(find.byTooltip("Vergrößern"), findsOneWidget);
      expect(find.byTooltip("Verkleinern"), findsOneWidget);
    });

    testWidgets("leaves the credit to MapLibre's own (i) in an app", (tester) async {
      await pumpComponent(tester, sized(sketchMap(_Calls())));

      expect(tester.widget<MapLibreMap>(find.byType(MapLibreMap)).attributionEnabled, isTrue);
      expect(find.byType(RuviaMapAttribution), findsNothing);
    });

    testWidgets("credits the map behind its own folded (i) in a browser, in the bottom right corner", (tester) async {
      RuviaAreaSketchMap.debugRunsOnWeb = true;
      addTearDown(() => RuviaAreaSketchMap.debugRunsOnWeb = false);

      await pumpComponent(tester, sized(sketchMap(_Calls())));

      expect(tester.widget<MapLibreMap>(find.byType(MapLibreMap)).attributionEnabled, isFalse);
      expect(find.byTooltip("Kartenquellen zeigen"), findsOneWidget);
      final corner = tester.getBottomRight(find.byType(RuviaAreaSketchMap));
      expect(tester.getBottomRight(find.byKey(const Key("mapAttributionButton"))), corner - const Offset(RuviaSpacing.space2, RuviaSpacing.space2));
    });
  });

  group("RuviaAreaSketchMap on a loaded style", () {
    late List<RecordingMapPlatform> platforms;

    setUp(() => platforms = RecordingMapPlatform.install(addTearDown));

    Future<RecordingMapPlatform> pumpLoadedMap(WidgetTester tester, RuviaAreaSketchMap map, {ThemeData? theme}) async {
      await pumpComponent(tester, sized(map), theme: theme);
      await tester.pump();
      platforms.single.loadStyle();
      await tester.pumpAndSettle();
      return platforms.single;
    }

    testWidgets("draws the sketch, its handles, the guides and the problems", (tester) async {
      final guide = RuviaMapArea(geometry: _triangle.toGeometry()!);
      final platform = await pumpLoadedMap(tester, sketchMap(_Calls(), sketch: _triangle, guides: [guide], problems: [_d]));

      expect(platform.sources["ruvia-sketch-areas"], sketchAreasFeatureCollection(_triangle));
      expect(platform.sources["ruvia-sketch-lines"], sketchLinesFeatureCollection(_triangle));
      expect(platform.sources["ruvia-sketch-handles"], sketchHandlesFeatureCollection(_triangle));
      expect(platform.sources["ruvia-sketch-guides"]!["features"], hasLength(1));
      expect(platform.sources["ruvia-sketch-problems"]!["features"], hasLength(1));
      expect(platform.layers["ruvia-sketch-guides-outline"]!.properties["line-dasharray"], [3, 2]);
      expect(platform.layers["ruvia-sketch-line-faulty"]!.properties["line-dasharray"], [2, 1.5]);
      expect(platform.layers.keys, isNot(contains("ruvia-sketch-line-timed")));
      expect(platform.layers["ruvia-sketch-problems"]!.properties["circle-stroke-color"], "#c8553d");
    });

    testWidgets("draws the guides muted with their labels, and a faulty guide in error", (tester) async {
      final beside = RuviaMapArea(geometry: _triangle.toGeometry()!, label: "Hagenow Land");
      final overlapped = RuviaMapArea(geometry: _triangle.toGeometry()!, label: "Wittenburg", type: RuviaMapAreaType.faulty);
      final platform = await pumpLoadedMap(tester, sketchMap(_Calls(), guides: [beside, overlapped]));

      expect(platform.sources["ruvia-sketch-guide-labels"], areaLabelsFeatureCollection([beside, overlapped]));
      expect((platform.sources["ruvia-sketch-guide-labels"]!["features"] as List).map((feature) => feature["properties"]["label"]), [
        "Hagenow Land",
        "Wittenburg",
      ]);
      final byType = [
        "match",
        ["get", "type"],
        "faulty",
        "#c8553d",
        "#4d5a76",
      ];
      expect(platform.layers["ruvia-sketch-guides-fill"]!.properties["fill-color"], byType);
      expect(platform.layers["ruvia-sketch-guides-outline"]!.properties["line-color"], byType);
      expect(platform.layers["ruvia-sketch-guides-fill"]!.properties["fill-opacity"], [
        "match",
        ["get", "type"],
        "faulty",
        0.10,
        0.06,
      ]);
      final labels = platform.layers["ruvia-sketch-guide-labels"]!;
      expect(labels.sourceId, "ruvia-sketch-guide-labels");
      expect(labels.properties["text-field"], ["get", "label"]);
      expect(labels.properties["text-color"], "#4d5a76");
    });

    testWidgets("lets only the handles take clicks and drags, each kind drawn by its own layer", (tester) async {
      final platform = await pumpLoadedMap(tester, sketchMap(_Calls(), sketch: _triangle));

      expect(platform.interactiveLayers, ["ruvia-sketch-handles-hit"]);
      expect(platform.layers["ruvia-sketch-handles-hit"]!.sourceId, "ruvia-sketch-handles");
      expect(platform.layers["ruvia-sketch-handles-hit"]!.properties["circle-opacity"], 0);
      expect(platform.layers["ruvia-sketch-vertices"]!.filter, [
        "==",
        ["get", "kind"],
        "vertex",
      ]);
      expect(platform.layers["ruvia-sketch-midpoints"]!.filter, [
        "==",
        ["get", "kind"],
        "midpoint",
      ]);
      expect(platform.layers["ruvia-sketch-start"]!.properties["circle-color"], "#8fd3b6");
      expect(platform.layers["ruvia-sketch-selected"]!.properties["circle-color"], "#1d2b4f");
    });

    testWidgets("frames the sketch and the guides once the style has loaded", (tester) async {
      final guide = RuviaMapArea(
        geometry: const RuviaAreaSketch(
          parts: [
            RuviaSketchPart(points: [_a, _b, _d], closed: true),
          ],
        ).toGeometry()!,
      );
      final platform = await pumpLoadedMap(tester, sketchMap(_Calls(), sketch: _triangle, guides: [guide]));

      expect(platform.cameraMoves.single, [
        "newLatLngBounds",
        [
          [closeTo(53.30, 1e-9), closeTo(11.40, 1e-9)],
          [closeTo(53.40, 1e-9), closeTo(11.60, 1e-9)],
        ],
        32.0,
        32.0,
        32.0,
        64.0,
      ]);
    });

    testWidgets("goes to the place to focus on when there is nothing to frame", (tester) async {
      final platform = await pumpLoadedMap(tester, sketchMap(_Calls(), focus: _a));

      expect(platform.cameraMoves.single, [
        "newLatLngZoom",
        [closeTo(53.30, 1e-9), closeTo(11.40, 1e-9)],
        13.0,
      ]);
    });

    testWidgets("stays over Germany with nothing to frame and no place to focus on", (tester) async {
      final platform = await pumpLoadedMap(tester, sketchMap(_Calls()));

      expect(platform.cameraMoves, isEmpty);
    });

    testWidgets("flies to a new place to focus on", (tester) async {
      final calls = _Calls();
      final platform = await pumpLoadedMap(tester, sketchMap(calls, sketch: _triangle));
      platform.cameraMoves.clear();

      await pumpComponent(tester, sized(sketchMap(calls, sketch: _triangle, focus: _d)));
      await tester.pumpAndSettle();

      expect(platform.cameraMoves.single, [
        "newLatLngZoom",
        [closeTo(53.40, 1e-9), closeTo(11.40, 1e-9)],
        13.0,
      ]);

      await pumpComponent(tester, sized(sketchMap(calls, sketch: _triangle.removePart(0), focus: _d)));
      await tester.pumpAndSettle();

      expect(platform.cameraMoves, hasLength(1));
    });

    testWidgets("frames a single point at the zoom of a town", (tester) async {
      final platform = await pumpLoadedMap(tester, sketchMap(_Calls(), sketch: const RuviaAreaSketch().addPoint(_c)));

      expect(platform.cameraMoves.single, [
        "newLatLngZoom",
        [closeTo(53.40, 1e-9), closeTo(11.60, 1e-9)],
        13.0,
      ]);
    });

    testWidgets("neither draws nor flies before its style has loaded, and draws the latest sketch once it has", (tester) async {
      final calls = _Calls();
      await pumpComponent(tester, sized(sketchMap(calls)));
      await tester.pump();
      final platform = platforms.single;

      await pumpComponent(tester, sized(sketchMap(calls, sketch: _triangle, focus: _d)));
      await tester.pump();
      expect(platform.sourceUpdates, isEmpty);
      expect(platform.cameraMoves, isEmpty);

      platform.loadStyle();
      await tester.pumpAndSettle();
      expect(platform.sources["ruvia-sketch-handles"], sketchHandlesFeatureCollection(_triangle));
    });

    testWidgets("draws no line to the mouse before its style has loaded", (tester) async {
      await pumpComponent(tester, sized(sketchMap(_Calls(), sketch: const RuviaAreaSketch().addPoint(_a))));
      await tester.pump();
      final platform = platforms.single;

      platform.moveMouse(const LatLng(53.40, 11.60));
      await tester.pump();

      expect(platform.sourceUpdates, isEmpty);
    });

    testWidgets("draws a sketch that changes while the style's layers are being added", (tester) async {
      final calls = _Calls();
      await pumpComponent(tester, sized(sketchMap(calls)));
      await tester.pump();
      final platform = platforms.single..holdSources = Completer<void>();
      platform.loadStyle();
      await tester.pump();

      await pumpComponent(tester, sized(sketchMap(calls, sketch: _triangle)));
      platform.holdSources!.complete();
      await tester.pumpAndSettle();

      expect(platform.sources["ruvia-sketch-areas"], sketchAreasFeatureCollection(_triangle));
    });

    testWidgets("stops quietly when it goes away while its style's layers are being added", (tester) async {
      await pumpComponent(tester, sized(sketchMap(_Calls(), sketch: _triangle)));
      await tester.pump();
      final platform = platforms.single..holdSources = Completer<void>();
      platform.loadStyle();
      await tester.pump();

      await pumpComponent(tester, const SizedBox());
      platform.holdSources!.complete();
      await tester.pumpAndSettle();

      expect(tester.takeException(), isNull);
      expect(platform.languages, isEmpty);
      expect(platform.cameraMoves, isEmpty);
    });

    testWidgets("waits for the dark style before it draws again when the theme turns dark", (tester) async {
      final calls = _Calls();
      final platform = await pumpLoadedMap(tester, sketchMap(calls));
      platform.sourceUpdates.clear();

      await pumpComponent(tester, sized(sketchMap(calls)), theme: darkThemeData);
      await tester.pumpAndSettle();
      expect(platform.styles.last, RuviaAreaMap.darkStyle);
      await pumpComponent(tester, sized(sketchMap(calls, sketch: _triangle)), theme: darkThemeData);
      await tester.pumpAndSettle();
      expect(platform.sourceUpdates, isEmpty);

      platform.loadStyle();
      await tester.pumpAndSettle();
      expect(platform.sources["ruvia-sketch-handles"], sketchHandlesFeatureCollection(_triangle));
      expect(platform.layers["ruvia-sketch-line-regular"]!.properties["line-color"], RuviaColors.dark.primary.toHexStringRGB());
    });

    testWidgets("redraws when the sketch, the selection, the problems or the guides change", (tester) async {
      final calls = _Calls();
      final platform = await pumpLoadedMap(tester, sketchMap(calls));
      expect(platform.sources["ruvia-sketch-handles"]!["features"], isEmpty);
      const third = RuviaSketchVertex(part: 0, index: 2);

      Future<void> show(RuviaAreaSketchMap map) async {
        platform.sourceUpdates.clear();
        await pumpComponent(tester, sized(map));
        await tester.pumpAndSettle();
      }

      await show(sketchMap(calls, sketch: _triangle));
      expect(platform.sources["ruvia-sketch-handles"], sketchHandlesFeatureCollection(_triangle));

      await show(sketchMap(calls, sketch: _triangle, selected: third));
      expect(platform.sources["ruvia-sketch-handles"], sketchHandlesFeatureCollection(_triangle, selected: third));

      await show(sketchMap(calls, sketch: _triangle, selected: third, faulty: true));
      expect(platform.sources["ruvia-sketch-areas"], sketchAreasFeatureCollection(_triangle, faulty: true));

      await show(sketchMap(calls, sketch: _triangle, selected: third, faulty: true, problems: [_d]));
      expect(platform.sources["ruvia-sketch-problems"]!["features"], hasLength(1));

      await show(
        sketchMap(
          calls,
          sketch: _triangle,
          selected: third,
          faulty: true,
          problems: [_d],
          guides: [RuviaMapArea(geometry: _triangle.toGeometry()!)],
        ),
      );
      expect(platform.sources["ruvia-sketch-guides"]!["features"], hasLength(1));
      expect(platform.sources["ruvia-sketch-guide-labels"]!["features"], isEmpty);

      await show(
        sketchMap(
          calls,
          sketch: _triangle,
          selected: third,
          faulty: true,
          problems: [_d],
          guides: [RuviaMapArea(geometry: _triangle.toGeometry()!, label: "Hagenow Land")],
        ),
      );
      expect(platform.sources["ruvia-sketch-guide-labels"]!["features"], hasLength(1));

      await show(
        sketchMap(
          calls,
          sketch: _triangle,
          selected: third,
          faulty: true,
          problems: [_d],
          guides: [RuviaMapArea(geometry: _triangle.toGeometry()!, label: "Hagenow Land")],
        ),
      );
      expect(platform.sourceUpdates, isEmpty);
    });

    testWidgets("tells a click on the map, on a point and on the middle of a side apart", (tester) async {
      final calls = _Calls();
      final platform = await pumpLoadedMap(tester, sketchMap(calls, sketch: _triangle));

      platform.clickMap(const LatLng(53.35, 11.45));
      platform.tapFeature("v:0:1", const LatLng(53.30, 11.60));
      platform.tapFeature("m:0:0", const LatLng(53.31, 11.49));
      platform.tapFeature("m:0:2", const LatLng(53.36, 11.49));
      platform.tapFeature("not-a-handle", const LatLng(53.30, 11.60));

      expect(calls.log, ["map 11.450,53.350", "vertex 0:1", "midpoint 0:0 11.500,53.300", "midpoint 0:2 11.500,53.350"]);
    });

    testWidgets("takes the place of the click for the middle of a side it no longer has", (tester) async {
      final calls = _Calls();
      final platform = await pumpLoadedMap(tester, sketchMap(calls, sketch: _triangle));

      platform.tapFeature("m:1:0", const LatLng(53.31, 11.49));
      platform.tapFeature("m:0:3", const LatLng(53.32, 11.48));

      expect(calls.log, ["midpoint 1:0 11.490,53.310", "midpoint 0:3 11.480,53.320"]);
    });

    testWidgets("reports every step of dragging a point", (tester) async {
      final calls = _Calls();
      final platform = await pumpLoadedMap(tester, sketchMap(calls, sketch: _triangle));

      platform.dragFeature("v:0:2", const LatLng(53.41, 11.61), "start");
      platform.dragFeature("v:0:2", const LatLng(53.42, 11.62), "drag");
      platform.dragFeature("v:0:2", const LatLng(53.43, 11.63), "end");

      expect(calls.log, ["moved 0:2 11.610,53.410", "moved 0:2 11.620,53.420", "moved 0:2 11.630,53.430"]);
    });

    testWidgets("turns the dragged middle of a side into a new point, then moves that one", (tester) async {
      final calls = _Calls();
      final platform = await pumpLoadedMap(tester, sketchMap(calls, sketch: _triangle));

      platform.dragFeature("m:0:1", const LatLng(53.36, 11.62), "start");
      platform.dragFeature("m:0:1", const LatLng(53.37, 11.63), "drag");
      platform.dragFeature("m:0:1", const LatLng(53.38, 11.64), "end");
      platform.dragFeature("v:0:0", const LatLng(53.29, 11.39), "start");

      expect(calls.log, ["midpoint 0:1 11.620,53.360", "moved 0:2 11.630,53.370", "moved 0:2 11.640,53.380", "moved 0:0 11.390,53.290"]);
    });

    testWidgets("ignores the drag of a middle of a side it did not see start, and of anything but a handle", (tester) async {
      final calls = _Calls();
      final platform = await pumpLoadedMap(tester, sketchMap(calls, sketch: _triangle));

      platform.dragFeature("m:0:1", const LatLng(53.37, 11.63), "drag");
      platform.dragFeature("m:0:1", const LatLng(53.38, 11.64), "start");
      platform.dragFeature("m:0:1", const LatLng(53.39, 11.65), "end");
      platform.dragFeature("m:0:1", const LatLng(53.40, 11.66), "drag");
      platform.dragFeature("not-a-handle", const LatLng(53.40, 11.66), "start");

      expect(calls.log, ["midpoint 0:1 11.640,53.380", "moved 0:2 11.650,53.390"]);
    });

    testWidgets("draws a line from the last point to the mouse while a line is drawn", (tester) async {
      final calls = _Calls();
      final drawing = const RuviaAreaSketch().addPoint(_a);
      final platform = await pumpLoadedMap(tester, sketchMap(calls, sketch: drawing));

      platform.moveMouse(const LatLng(53.40, 11.60));
      await tester.pump();

      const mouse = LatLng(53.40, 11.60);
      final cursor = RuviaMapPoint(latitude: mouse.latitude, longitude: mouse.longitude);
      expect(platform.sources["ruvia-sketch-lines"], sketchLinesFeatureCollection(drawing, cursor: cursor));
    });

    testWidgets("draws no line to the mouse while nothing is being drawn", (tester) async {
      final calls = _Calls();
      final platform = await pumpLoadedMap(tester, sketchMap(calls, sketch: _triangle));

      platform.sourceUpdates.clear();
      platform.moveMouse(const LatLng(53.40, 11.60));
      await tester.pump();

      expect(platform.sourceUpdates, isEmpty);
      expect(platform.sources["ruvia-sketch-lines"], sketchLinesFeatureCollection(_triangle));
    });

    testWidgets("drops the line to the mouse once the line is closed, until the mouse moves again", (tester) async {
      final calls = _Calls();
      final drawing = const RuviaAreaSketch().addPoint(_a).addPoint(_b).addPoint(_c);
      final platform = await pumpLoadedMap(tester, sketchMap(calls, sketch: drawing));
      platform.moveMouse(const LatLng(53.40, 11.40));
      await tester.pump();

      await pumpComponent(tester, sized(sketchMap(calls, sketch: drawing.close())));
      await tester.pumpAndSettle();
      final next = drawing.close().addPoint(_d);
      await pumpComponent(tester, sized(sketchMap(calls, sketch: next)));
      await tester.pumpAndSettle();

      expect(platform.sources["ruvia-sketch-lines"], sketchLinesFeatureCollection(next));
    });

    testWidgets("colours its layers for the dark theme there", (tester) async {
      final platform = await pumpLoadedMap(tester, sketchMap(_Calls(), sketch: _triangle), theme: darkThemeData);

      expect(platform.layers["ruvia-sketch-line-regular"]!.properties["line-color"], RuviaColors.dark.primary.toHexStringRGB());
    });

    testWidgets("writes the names on the base map in the app's language", (tester) async {
      final platform = await pumpLoadedMap(tester, sketchMap(_Calls(), sketch: _triangle));

      expect(platform.languages, ["de"]);
    });
  });
}
