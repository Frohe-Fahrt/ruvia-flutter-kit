import "dart:async";

import "package:flutter/material.dart";
import "package:flutter_test/flutter_test.dart";
import "package:maplibre_gl/maplibre_gl.dart";
import "package:ruvia_kit/ruvia_kit.dart";
import "package:ruvia_kit/presentation/components/map/ruvia_map_geojson.dart";
import "package:ruvia_kit/testing.dart";

import "../../../helpers/recording_map_platform.dart";
import "../../../helpers/screen_test_harness.dart";

void main() {
  Widget sized(Widget child) => SizedBox(width: 400, height: 300, child: child);

  group("RuviaAreaMap", () {
    setUp(() => addTearDown(useMapPlaceholder()));

    testWidgets("draws OpenFreeMap's Positron in the light theme", (tester) async {
      await pumpComponent(tester, sized(const RuviaAreaMap()));

      expect(tester.widget<MapLibreMap>(find.byType(MapLibreMap)).styleString, "https://tiles.openfreemap.org/styles/positron");
    });

    testWidgets("draws OpenFreeMap's Dark in the dark theme", (tester) async {
      await pumpComponent(tester, sized(const RuviaAreaMap()), theme: darkThemeData);

      expect(tester.widget<MapLibreMap>(find.byType(MapLibreMap)).styleString, "https://tiles.openfreemap.org/styles/dark");
    });

    testWidgets("keeps the map flat and leaves out MapLibre's logo and compass", (tester) async {
      await pumpComponent(tester, sized(const RuviaAreaMap()));

      final map = tester.widget<MapLibreMap>(find.byType(MapLibreMap));
      expect(map.rotateGesturesEnabled, isFalse);
      expect(map.tiltGesturesEnabled, isFalse);
      expect(map.logoEnabled, isFalse);
      expect(map.compassEnabled, isFalse);
      expect(map.attributionButtonPosition, AttributionButtonPosition.bottomRight);
      expect(map.attributionButtonColor, RuviaColors.light.inkMuted);
    });

    testWidgets("zooms with pinches and the mouse wheel in an app", (tester) async {
      await pumpComponent(tester, sized(const RuviaAreaMap()));

      expect(tester.widget<MapLibreMap>(find.byType(MapLibreMap)).zoomGesturesEnabled, isTrue);
    });

    testWidgets("leaves the mouse wheel to the page in a browser, and zooms with a double click", (tester) async {
      RuviaAreaMap.debugRunsOnWeb = true;
      addTearDown(() => RuviaAreaMap.debugRunsOnWeb = false);

      await pumpComponent(tester, sized(const RuviaAreaMap()));

      final map = tester.widget<MapLibreMap>(find.byType(MapLibreMap));
      expect(map.zoomGesturesEnabled, isFalse);
      expect(map.doubleClickZoomEnabled, isTrue);
    });

    testWidgets("has zoom buttons named in German", (tester) async {
      await pumpComponent(tester, sized(const RuviaAreaMap()));

      expect(find.byTooltip("Vergrößern"), findsOneWidget);
      expect(find.byTooltip("Verkleinern"), findsOneWidget);
    });

    testWidgets("draws the map through the placeholder of the tests", (tester) async {
      await pumpComponent(tester, sized(const RuviaAreaMap()));

      expect(find.byKey(const Key("ruviaMapPlaceholder")), findsOneWidget);
    });
  });

  group("RuviaAreaMap on a loaded style", () {
    const parchim = RuviaMapArea(
      geometry: {
        "type": "Polygon",
        "coordinates": [
          [
            [11.78, 53.40],
            [11.92, 53.40],
            [11.86, 53.48],
            [11.78, 53.40],
          ],
        ],
      },
    );
    const bowTie = RuviaMapArea(
      type: RuviaMapAreaType.faulty,
      geometry: {
        "type": "Polygon",
        "coordinates": [
          [
            [11.98, 53.38],
            [12.08, 53.44],
            [12.08, 53.38],
            [11.98, 53.44],
            [11.98, 53.38],
          ],
        ],
      },
    );
    const crossing = RuviaMapPoint(latitude: 53.41, longitude: 12.03);

    late List<RecordingMapPlatform> platforms;

    setUp(() => platforms = RecordingMapPlatform.install(addTearDown));

    Future<RecordingMapPlatform> pumpLoadedMap(WidgetTester tester, RuviaAreaMap map, {ThemeData? theme}) async {
      await pumpComponent(tester, sized(map), theme: theme);
      await tester.pump();
      platforms.single.loadStyle();
      await tester.pumpAndSettle();
      return platforms.single;
    }

    testWidgets("draws the areas as surfaces, their rings as outlines and the points as rings", (tester) async {
      final platform = await pumpLoadedMap(tester, const RuviaAreaMap(areas: [parchim, bowTie], points: [crossing]));

      expect(platform.sources.keys, unorderedEquals(["ruvia-areas", "ruvia-area-outlines", "ruvia-points"]));
      expect(platform.sources["ruvia-areas"], areasFeatureCollection([parchim, bowTie]));
      expect((platform.sources["ruvia-area-outlines"]!["features"] as List).map((feature) => feature["geometry"]["type"]), ["LineString", "LineString"]);
      expect(platform.layers["ruvia-areas-fill"]!.sourceId, "ruvia-areas");
      expect(platform.layers["ruvia-areas-fill"]!.properties["fill-color"], [
        "match",
        ["get", "type"],
        "faulty",
        "#c8553d",
        "#1d2b4f",
      ]);
      expect(platform.layers["ruvia-areas-outline"]!.sourceId, "ruvia-area-outlines");
      expect(platform.layers["ruvia-areas-outline"]!.filter, [
        "==",
        ["get", "type"],
        "regular",
      ]);
      expect(platform.layers["ruvia-areas-faulty-outline"]!.sourceId, "ruvia-area-outlines");
      expect(platform.layers["ruvia-areas-faulty-outline"]!.filter, [
        "==",
        ["get", "type"],
        "faulty",
      ]);
      expect(platform.layers["ruvia-areas-faulty-outline"]!.properties["line-dasharray"], [2, 1.5]);
      expect(platform.layers["ruvia-points"]!.sourceId, "ruvia-points");
      expect(platform.layers["ruvia-points"]!.properties["circle-stroke-color"], "#c8553d");
    });

    testWidgets("frames every area and point, above the attribution", (tester) async {
      final platform = await pumpLoadedMap(tester, const RuviaAreaMap(areas: [parchim, bowTie], points: [crossing]));

      expect(platform.cameraMoves.last, [
        "newLatLngBounds",
        [
          [closeTo(53.38, 1e-9), closeTo(11.78, 1e-9)],
          [closeTo(53.48, 1e-9), closeTo(12.08, 1e-9)],
        ],
        32.0,
        32.0,
        32.0,
        48.0,
      ]);
    });

    testWidgets("stays on its first view without areas and points", (tester) async {
      final platform = await pumpLoadedMap(tester, const RuviaAreaMap());

      expect(platform.cameraMoves, isEmpty);
      expect(platform.sources["ruvia-areas"]!["features"], isEmpty);
    });

    testWidgets("shows new areas without a new style, and frames them", (tester) async {
      final platform = await pumpLoadedMap(tester, const RuviaAreaMap(areas: [parchim]));

      await pumpComponent(tester, sized(const RuviaAreaMap(areas: [bowTie], points: [crossing])));
      await tester.pumpAndSettle();

      expect(platform.sources["ruvia-areas"], areasFeatureCollection([bowTie]));
      expect(platform.sources["ruvia-points"]!["features"], hasLength(1));
      expect((platform.sources["ruvia-area-outlines"]!["features"] as List).single["properties"], {"type": "faulty"});
      expect((platform.cameraMoves.last[1] as List).first, [closeTo(53.38, 1e-9), closeTo(11.98, 1e-9)]);
    });

    testWidgets("shows areas that come while the style's layers are being added", (tester) async {
      await pumpComponent(tester, sized(const RuviaAreaMap(areas: [parchim])));
      await tester.pump();
      final platform = platforms.single..holdSources = Completer<void>();
      platform.loadStyle();
      await tester.pump();

      await pumpComponent(tester, sized(const RuviaAreaMap(areas: [bowTie])));
      platform.holdSources!.complete();
      await tester.pumpAndSettle();

      expect(platform.sources["ruvia-areas"], areasFeatureCollection([bowTie]));
      expect((platform.cameraMoves.last[1] as List).first, [closeTo(53.38, 1e-9), closeTo(11.98, 1e-9)]);
    });

    testWidgets("loads OpenFreeMap's Dark and draws in the dark colours when the theme turns dark", (tester) async {
      final platform = await pumpLoadedMap(tester, const RuviaAreaMap(areas: [parchim]));

      await pumpComponent(tester, sized(const RuviaAreaMap(areas: [parchim])), theme: darkThemeData);
      // Past the middle of the theme's animation: the map has asked for the dark style,
      // while the colours of the theme are still on their way from light to dark.
      await tester.pump(const Duration(milliseconds: 150));
      platform.loadStyle();
      await tester.pump();
      await tester.pumpAndSettle();

      expect(platform.styles, ["https://tiles.openfreemap.org/styles/positron", "https://tiles.openfreemap.org/styles/dark"]);
      expect(platform.layers["ruvia-areas-fill"]!.properties["fill-color"], [
        "match",
        ["get", "type"],
        "faulty",
        "#e8806a",
        "#8fd3b6",
      ]);
      expect(platform.layers["ruvia-areas-outline"]!.properties["line-color"], "#8fd3b6");
    });
  });
}
