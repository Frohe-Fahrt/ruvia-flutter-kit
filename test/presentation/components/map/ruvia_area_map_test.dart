import "dart:async";

import "package:flutter/material.dart";
import "package:flutter_test/flutter_test.dart";
import "package:maplibre_gl/maplibre_gl.dart";
import "package:ruvia_kit/ruvia_kit.dart";
import "package:ruvia_kit/presentation/components/map/ruvia_map_attribution.dart";
import "package:ruvia_kit/presentation/components/map/ruvia_map_geojson.dart";
import "package:ruvia_kit/presentation/components/map/ruvia_route_arrow.dart";
import "package:ruvia_kit/presentation/components/map/ruvia_vehicle_badge.dart";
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

    testWidgets("draws OpenFreeMap's Fiord in the dark theme, whose labels read on its navy", (tester) async {
      await pumpComponent(tester, sized(const RuviaAreaMap()), theme: darkThemeData);

      expect(tester.widget<MapLibreMap>(find.byType(MapLibreMap)).styleString, "https://tiles.openfreemap.org/styles/fiord");
    });

    testWidgets("takes no stop of Tab itself in a browser, where an element of the page would get one: its buttons are the stops", (tester) async {
      await pumpComponent(tester, sized(const RuviaAreaMap()));

      expect(
        find.ancestor(of: find.byType(MapLibreMap), matching: find.byWidgetPredicate((widget) => widget is ExcludeFocus && widget.excluding)),
        findsOneWidget,
      );
      expect(find.ancestor(of: find.byTooltip("Vergrößern"), matching: find.byType(ExcludeFocus)), findsNothing);
    });

    testWidgets("keeps the map flat and leaves out MapLibre's logo and compass", (tester) async {
      await pumpComponent(tester, sized(const RuviaAreaMap()));

      final map = tester.widget<MapLibreMap>(find.byType(MapLibreMap));
      expect(map.rotateGesturesEnabled, isFalse);
      expect(map.tiltGesturesEnabled, isFalse);
      expect(map.logoEnabled, isFalse);
      expect(map.compassEnabled, isFalse);
    });

    testWidgets("leaves the credit to MapLibre's own (i) in an app, in the theme's muted ink", (tester) async {
      await pumpComponent(tester, sized(const RuviaAreaMap()));

      final map = tester.widget<MapLibreMap>(find.byType(MapLibreMap));
      expect(map.attributionEnabled, isTrue);
      expect(map.attributionButtonPosition, AttributionButtonPosition.bottomRight);
      expect(map.attributionButtonColor, RuviaColors.light.inkMuted);
      expect(find.byType(RuviaMapAttribution), findsNothing);
    });

    testWidgets("credits the map behind its own folded (i) in a browser, in the bottom right corner", (tester) async {
      RuviaAreaMap.debugRunsOnWeb = true;
      addTearDown(() => RuviaAreaMap.debugRunsOnWeb = false);

      await pumpComponent(tester, sized(const RuviaAreaMap()));

      expect(tester.widget<MapLibreMap>(find.byType(MapLibreMap)).attributionEnabled, isFalse);
      expect(find.byTooltip("Kartenquellen zeigen"), findsOneWidget);
      expect(find.text("OpenStreetMap"), findsNothing);
      final corner = tester.getBottomRight(find.byType(RuviaAreaMap));
      expect(tester.getBottomRight(find.byKey(const Key("mapAttributionButton"))), corner - const Offset(RuviaSpacing.space2, RuviaSpacing.space2));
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

    testWidgets("zooms with the mouse wheel in a browser when it fills the screen, and has square corners", (tester) async {
      RuviaAreaMap.debugRunsOnWeb = true;
      addTearDown(() => RuviaAreaMap.debugRunsOnWeb = false);

      await pumpComponent(tester, sized(const RuviaAreaMap(fillsScreen: true)));

      expect(tester.widget<MapLibreMap>(find.byType(MapLibreMap)).zoomGesturesEnabled, isTrue);
      expect(tester.widget<ClipRRect>(find.byType(ClipRRect).first).borderRadius, BorderRadius.zero);
    });

    testWidgets("has rounded corners inside a page", (tester) async {
      await pumpComponent(tester, sized(const RuviaAreaMap()));

      expect(tester.widget<ClipRRect>(find.byType(ClipRRect).first).borderRadius, BorderRadius.circular(RuviaRadius.md));
    });

    testWidgets("starts over Germany", (tester) async {
      await pumpComponent(tester, sized(const RuviaAreaMap()));

      final map = tester.widget<MapLibreMap>(find.byType(MapLibreMap));
      expect(map.initialCameraPosition, const CameraPosition(target: LatLng(51.16, 10.45), zoom: 5));
      expect(map.trackCameraPosition, isFalse);
      expect(map.onCameraIdle, isNull);
    });

    testWidgets("starts at its center, at street level", (tester) async {
      await pumpComponent(tester, sized(const RuviaAreaMap(center: RuviaMapPoint(latitude: 53.3268, longitude: 11.4999))));

      expect(tester.widget<MapLibreMap>(find.byType(MapLibreMap)).initialCameraPosition, const CameraPosition(target: LatLng(53.3268, 11.4999), zoom: 16));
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

    testWidgets("dims the map around the areas, outlines their rings, fills only a faulty area and draws the points as rings", (tester) async {
      final platform = await pumpLoadedMap(tester, const RuviaAreaMap(areas: [parchim, bowTie], points: [crossing]));

      expect(
        platform.sources.keys,
        unorderedEquals(["ruvia-areas-mask", "ruvia-areas", "ruvia-area-outlines", "ruvia-area-labels", "ruvia-points", "ruvia-markers", "ruvia-routes"]),
      );
      expect(platform.sources["ruvia-area-labels"]!["features"], isEmpty);
      expect(platform.sources["ruvia-markers"]!["features"], isEmpty);
      expect(platform.sources["ruvia-routes"]!["features"], isEmpty);
      expect(platform.sources["ruvia-areas-mask"], maskFeatureCollection([parchim, bowTie]));
      expect(platform.sources["ruvia-areas-mask"]!["features"], hasLength(1));
      expect(platform.sources["ruvia-areas"], areasFeatureCollection([parchim, bowTie]));
      expect((platform.sources["ruvia-area-outlines"]!["features"] as List).map((feature) => feature["geometry"]["type"]), ["LineString", "LineString"]);
      // The mask comes first, below everything the map draws on it.
      expect(platform.layers.keys.first, "ruvia-areas-mask");
      expect(platform.layers["ruvia-areas-mask"]!.sourceId, "ruvia-areas-mask");
      expect(platform.layers["ruvia-areas-mask"]!.properties["fill-color"], "#121a2e");
      expect(platform.layers["ruvia-areas-mask"]!.properties["fill-opacity"], 0.22);
      expect(platform.layers.keys, isNot(contains("ruvia-areas-fill")));
      expect(platform.layers["ruvia-areas-faulty-fill"]!.sourceId, "ruvia-areas");
      expect(platform.layers["ruvia-areas-faulty-fill"]!.filter, [
        "==",
        ["get", "type"],
        "faulty",
      ]);
      expect(platform.layers["ruvia-areas-faulty-fill"]!.properties["fill-color"], "#c8553d");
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

    testWidgets("fills a timed area in gold with a dashed outline in ink, and cuts it out of the mask", (tester) async {
      final timed = RuviaMapArea(geometry: parchim.geometry, type: RuviaMapAreaType.timed);
      final platform = await pumpLoadedMap(tester, RuviaAreaMap(areas: [timed]));

      expect(platform.sources["ruvia-areas-mask"], maskFeatureCollection([timed]));
      expect(platform.sources["ruvia-areas-mask"]!["features"], hasLength(1));
      final fill = platform.layers["ruvia-areas-timed-fill"]!;
      expect(fill.sourceId, "ruvia-areas");
      expect(fill.filter, [
        "==",
        ["get", "type"],
        "timed",
      ]);
      expect(fill.properties["fill-color"], "#f2b134");
      expect(fill.properties["fill-opacity"], 0.28);
      final outline = platform.layers["ruvia-areas-timed-outline"]!;
      expect(outline.sourceId, "ruvia-area-outlines");
      expect(outline.filter, [
        "==",
        ["get", "type"],
        "timed",
      ]);
      expect(outline.properties["line-color"], "#1d2b4f");
      expect(outline.properties["line-dasharray"], [3, 2]);
      final layerIds = platform.layers.keys.toList();
      expect(layerIds.indexOf("ruvia-areas-timed-fill"), lessThan(layerIds.indexOf("ruvia-areas-timed-outline")));
      expect(layerIds.indexOf("ruvia-area-labels"), greaterThan(layerIds.indexOf("ruvia-areas-timed-outline")));
    });

    testWidgets("writes each area's label in its middle, in ink on a halo of the surface, above the outlines", (tester) async {
      const zone = RuviaMapArea(geometry: {"type": "Polygon", "coordinates": []}, label: "Leer");
      final labelled = RuviaMapArea(geometry: parchim.geometry, label: "Parchim");
      final platform = await pumpLoadedMap(tester, RuviaAreaMap(areas: [labelled, bowTie, zone]));

      expect(platform.sources["ruvia-area-labels"], areaLabelsFeatureCollection([labelled, bowTie, zone]));
      expect((platform.sources["ruvia-area-labels"]!["features"] as List).map((feature) => feature["properties"]["label"]), ["Parchim"]);
      final labels = platform.layers["ruvia-area-labels"]!;
      expect(labels.sourceId, "ruvia-area-labels");
      expect(labels.properties["text-field"], ["get", "label"]);
      expect(labels.properties["text-font"], ["Noto Sans Bold"]);
      expect(labels.properties["text-color"], "#1d2b4f");
      expect(labels.properties["text-halo-color"], "#f9fafc");
      final layerIds = platform.layers.keys.toList();
      expect(layerIds.indexOf("ruvia-area-labels"), greaterThan(layerIds.indexOf("ruvia-areas-faulty-outline")));
      expect(layerIds.indexOf("ruvia-area-labels"), lessThan(layerIds.indexOf("ruvia-points")));
    });

    testWidgets("writes a new label when an area's label changes", (tester) async {
      final platform = await pumpLoadedMap(
        tester,
        RuviaAreaMap(
          areas: [RuviaMapArea(geometry: parchim.geometry, label: "Parchim")],
        ),
      );

      await pumpComponent(
        tester,
        sized(
          RuviaAreaMap(
            areas: [RuviaMapArea(geometry: parchim.geometry, label: "Parchim Stadt")],
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect((platform.sources["ruvia-area-labels"]!["features"] as List).map((feature) => feature["properties"]["label"]), ["Parchim Stadt"]);
    });

    testWidgets("writes the names on the base map in the app's language, where the style has them", (tester) async {
      final platform = await pumpLoadedMap(tester, const RuviaAreaMap(areas: [parchim]));

      expect(platform.languages, ["de"]);
      expect(platform.layers.keys, contains("ruvia-areas-mask"));
    });

    testWidgets("writes the names on the base map in English in an English app", (tester) async {
      await pumpLocalizedScreen(
        tester,
        Scaffold(
          body: Center(child: sized(const RuviaAreaMap(areas: [parchim]))),
        ),
        locale: const Locale("en"),
      );
      await tester.pump();
      platforms.single.loadStyle();
      await tester.pumpAndSettle();

      expect(platforms.single.languages, ["en"]);
    });

    testWidgets("writes the names in the app's language again when a new style loads", (tester) async {
      final platform = await pumpLoadedMap(tester, const RuviaAreaMap(areas: [parchim]));

      await pumpComponent(tester, sized(const RuviaAreaMap(areas: [parchim])), theme: darkThemeData);
      await tester.pump(const Duration(milliseconds: 150));
      platform.loadStyle();
      await tester.pumpAndSettle();

      expect(platform.languages, ["de", "de"]);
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
        64.0,
      ]);
    });

    testWidgets("when it frames no shapes, stays at its center and draws the shapes around it, also when they change", (tester) async {
      const center = RuviaMapPoint(latitude: 53.44, longitude: 11.85);
      final platform = await pumpLoadedMap(tester, const RuviaAreaMap(areas: [parchim], center: center, framesShapes: false));

      await pumpComponent(tester, sized(const RuviaAreaMap(areas: [parchim, bowTie], center: center, framesShapes: false)));
      await tester.pumpAndSettle();

      expect(tester.widget<MapLibreMap>(find.byType(MapLibreMap)).initialCameraPosition, const CameraPosition(target: LatLng(53.44, 11.85), zoom: 16));
      expect(platform.sources["ruvia-areas"]!["features"], hasLength(2));
      expect(platform.cameraMoves, isEmpty);
    });

    testWidgets("marks a pick-up in green and a drop-off in ink with a centre and a ring in the surface colour", (tester) async {
      const pickUp = RuviaMapMarker(latitude: 53.3268, longitude: 11.4999, type: RuviaMapMarkerType.pickUp);
      const dropOff = RuviaMapMarker(latitude: 53.2797, longitude: 11.5647, type: RuviaMapMarkerType.dropOff);

      final platform = await pumpLoadedMap(tester, const RuviaAreaMap(markers: [pickUp, dropOff]));

      expect(platform.sources["ruvia-markers"], markersFeatureCollection([pickUp, dropOff]));
      expect((platform.sources["ruvia-markers"]!["features"] as List).map((feature) => feature["properties"]["type"]), ["pickUp", "dropOff"]);
      expect(platform.layers["ruvia-markers"]!.sourceId, "ruvia-markers");
      expect(platform.layers["ruvia-markers"]!.properties["circle-color"], [
        "match",
        ["get", "type"],
        "dropOff",
        "#1d2b4f",
        "#2f9a74",
      ]);
      expect(platform.layers["ruvia-markers"]!.properties["circle-radius"], 7);
      expect(platform.layers["ruvia-markers"]!.properties["circle-stroke-color"], "#f9fafc");
      expect(platform.layers["ruvia-markers"]!.filter, [
        "match",
        ["get", "type"],
        ["pickUp", "dropOff"],
        true,
        false,
      ]);
      expect(platform.layers["ruvia-markers-centre"]!.filter, [
        "==",
        ["get", "type"],
        "dropOff",
      ]);
      expect(platform.layers["ruvia-markers-centre"]!.properties["circle-color"], "#f9fafc");
    });

    // The badge layer of vehicles of [type], and their cars' layer above it, as every vehicle type has them.
    void expectVehicleLayers(RecordingMapPlatform platform, String layerId, String type) {
      final filter = [
        "==",
        ["get", "type"],
        type,
      ];
      final badges = platform.layers[layerId]!;
      expect(badges.sourceId, "ruvia-markers");
      expect(badges.filter, filter);
      expect(badges.properties["icon-image"], [
        "case",
        ["has", "heading"],
        "ruvia-$type-badge-pointed",
        "ruvia-$type-badge",
      ]);
      expect(badges.properties["icon-rotate"], [
        "coalesce",
        ["get", "heading"],
        0,
      ]);
      expect(badges.properties["icon-rotation-alignment"], "map");
      expect(badges.properties["icon-allow-overlap"], true);
      expect(badges.properties["icon-ignore-placement"], true);
      final cars = platform.layers["$layerId-car"]!;
      expect(cars.sourceId, "ruvia-markers");
      expect(cars.filter, filter);
      expect(cars.properties["icon-image"], "ruvia-$type-car");
      expect(cars.properties["icon-allow-overlap"], true);
      expect(cars.properties["icon-ignore-placement"], true);
      expect(cars.properties, isNot(contains("icon-rotate")));
      expect(platform.interactiveLayers, isNot(contains(anyOf(layerId, "$layerId-car"))));
    }

    // The images of vehicles of [type]: a round and a pointed badge of [diameter] in [fill], outlined in [outline], and a car in [car].
    void expectVehicleImages(
      RecordingMapPlatform platform,
      String type, {
      required double diameter,
      required Color fill,
      required Color outline,
      required Color car,
    }) {
      for (final pointed in [false, true]) {
        final badge = platform.images["ruvia-$type-badge${pointed ? "-pointed" : ""}"]!;
        expect(badge.bytes, vehicleBadgePng(fill: fill, outline: outline, diameter: diameter, pointed: pointed, pixelRatio: 3));
        expect(badge.sdf, false);
        expect(badge.pixelRatio, 3.0);
      }
      final carImage = platform.images["ruvia-$type-car"]!;
      expect(carImage.bytes, vehicleCarPng(color: car, pixelRatio: 3));
      expect(carImage.pixelRatio, 3.0);
    }

    testWidgets("marks the vehicle with the largest badge, in gold with a navy car, above the stops", (tester) async {
      const pickUp = RuviaMapMarker(latitude: 53.3268, longitude: 11.4999, type: RuviaMapMarkerType.pickUp);
      const vehicle = RuviaMapMarker(latitude: 53.3000, longitude: 11.5300, type: RuviaMapMarkerType.vehicle);

      final platform = await pumpLoadedMap(tester, const RuviaAreaMap(markers: [pickUp, vehicle]));

      expect((platform.sources["ruvia-markers"]!["features"] as List).map((feature) => feature["properties"]["type"]), ["pickUp", "vehicle"]);
      expectVehicleLayers(platform, "ruvia-vehicle", "vehicle");
      expectVehicleImages(platform, "vehicle", diameter: 28, fill: const Color(0xFFF2B134), outline: const Color(0xFFF9FAFC), car: const Color(0xFF1D2B4F));
      final layerIds = platform.layers.keys.toList();
      expect(layerIds.indexOf("ruvia-vehicle"), greaterThan(layerIds.indexOf("ruvia-markers-centre")));
      expect(layerIds.indexOf("ruvia-vehicle-car"), layerIds.indexOf("ruvia-vehicle") + 1);
    });

    testWidgets("marks vehicles on plan with the smallest badges in primary, those that deviate in gold and those in trouble in error, each on a halo", (
      tester,
    ) async {
      const calm = RuviaMapMarker(latitude: 53.30, longitude: 11.53, type: RuviaMapMarkerType.vehicleCalm);
      const warning = RuviaMapMarker(latitude: 53.31, longitude: 11.54, type: RuviaMapMarkerType.vehicleWarning, label: "LUP-RB 205 · +9 Min.");
      const alert = RuviaMapMarker(latitude: 53.32, longitude: 11.55, type: RuviaMapMarkerType.vehicleAlert, label: "LUP-RB 214 · Notruf");

      final platform = await pumpLoadedMap(tester, const RuviaAreaMap(markers: [alert, calm, warning]));

      expect((platform.sources["ruvia-markers"]!["features"] as List).map((feature) => feature["properties"]), [
        {"type": "vehicleAlert", "order": 0, "label": "LUP-RB 214 · Notruf"},
        {"type": "vehicleCalm", "order": 1},
        {"type": "vehicleWarning", "order": 2, "label": "LUP-RB 205 · +9 Min."},
      ]);
      expectVehicleLayers(platform, "ruvia-vehicles-calm", "vehicleCalm");
      expectVehicleLayers(platform, "ruvia-vehicles-warning", "vehicleWarning");
      expectVehicleLayers(platform, "ruvia-vehicles-alert", "vehicleAlert");
      const surface = Color(0xFFF9FAFC);
      expectVehicleImages(platform, "vehicleCalm", diameter: 24, fill: const Color(0xFF1D2B4F), outline: surface, car: const Color(0xFFFFFFFF));
      expectVehicleImages(platform, "vehicleWarning", diameter: 26, fill: const Color(0xFFF2B134), outline: surface, car: const Color(0xFF1D2B4F));
      expectVehicleImages(platform, "vehicleAlert", diameter: 26, fill: const Color(0xFFC8553D), outline: surface, car: const Color(0xFFFFFFFF));
      expect(platform.layers, isNot(contains("ruvia-vehicles-calm-halo")));
      for (final (name, type, color) in [("warning", "vehicleWarning", "#f2b134"), ("alert", "vehicleAlert", "#c8553d")]) {
        final halo = platform.layers["ruvia-vehicles-$name-halo"]!;
        expect(halo.filter, [
          "==",
          ["get", "type"],
          type,
        ]);
        expect(halo.properties["circle-color"], color);
        expect(halo.properties["circle-radius"], 20);
        expect(halo.properties["circle-opacity"], 0.28);
      }
      // Calm below a ride's vehicle, deviations above it and alerts on top, each car above its badge, their labels above all but the unseen hits.
      final layerIds = platform.layers.keys.toList();
      expect(layerIds.sublist(layerIds.indexOf("ruvia-markers")), [
        "ruvia-markers",
        "ruvia-markers-centre",
        "ruvia-vehicles-calm",
        "ruvia-vehicles-calm-car",
        "ruvia-vehicle",
        "ruvia-vehicle-car",
        "ruvia-vehicles-warning-halo",
        "ruvia-vehicles-warning",
        "ruvia-vehicles-warning-car",
        "ruvia-vehicles-alert-halo",
        "ruvia-vehicles-alert",
        "ruvia-vehicles-alert-car",
        "ruvia-trip-labels",
        "ruvia-marker-labels",
        "ruvia-marker-hits",
      ]);
      expect(platform.layers["ruvia-marker-labels"]!.filter, [
        "all",
        ["has", "label"],
        [
          "match",
          ["get", "type"],
          ["stopPlace", "virtualStopPlace", "pickUp", "dropOff"],
          false,
          true,
        ],
      ]);
    });

    testWidgets("hands each vehicle's heading to its badge, which the layer turns", (tester) async {
      const going = RuviaMapMarker(latitude: 53.30, longitude: 11.53, type: RuviaMapMarkerType.vehicleCalm, heading: 135.5);
      const standing = RuviaMapMarker(latitude: 53.31, longitude: 11.54, type: RuviaMapMarkerType.vehicleCalm);

      final platform = await pumpLoadedMap(tester, const RuviaAreaMap(markers: [going, standing]));

      expect((platform.sources["ruvia-markers"]!["features"] as List).map((feature) => feature["properties"]), [
        {"type": "vehicleCalm", "order": 0, "heading": 135.5},
        {"type": "vehicleCalm", "order": 1},
      ]);
    });

    testWidgets("marks vehicles in the dark theme's colours", (tester) async {
      const calm = RuviaMapMarker(latitude: 53.30, longitude: 11.53, type: RuviaMapMarkerType.vehicleCalm);
      const warning = RuviaMapMarker(latitude: 53.31, longitude: 11.54, type: RuviaMapMarkerType.vehicleWarning);
      const alert = RuviaMapMarker(latitude: 53.32, longitude: 11.55, type: RuviaMapMarkerType.vehicleAlert);

      final platform = await pumpLoadedMap(tester, const RuviaAreaMap(markers: [calm, warning, alert]), theme: darkThemeData);

      const dark = RuviaColors.dark;
      expectVehicleImages(platform, "vehicleCalm", diameter: 24, fill: dark.primary, outline: dark.surface, car: dark.onPrimary);
      expectVehicleImages(platform, "vehicle", diameter: 28, fill: dark.gold, outline: dark.surface, car: dark.navy);
      expectVehicleImages(platform, "vehicleWarning", diameter: 26, fill: dark.gold, outline: dark.surface, car: dark.navy);
      expectVehicleImages(platform, "vehicleAlert", diameter: 26, fill: dark.error, outline: dark.surface, car: dark.onPrimary);
      expect(platform.layers["ruvia-vehicles-alert-halo"]!.properties["circle-color"], dark.error.toHexStringRGB());
    });

    testWidgets("marks stop places below a trip's ends, a stop as a disc with an H and a virtual stop as a smaller ring", (tester) async {
      const stop = StopPlace(id: "sp-1", name: "Hagenow, Markt", kind: StopPlaceKind.stop, latitude: 53.4321, longitude: 11.1877);
      const corner = StopPlace(id: "sp-2", name: "Lange Straße/Ecke Kirchstraße", kind: StopPlaceKind.virtualStop, latitude: 53.4301, longitude: 11.1901);
      final markers = [
        RuviaMapMarker.atStopPlace(stop),
        RuviaMapMarker.atStopPlace(corner),
        const RuviaMapMarker(latitude: 53.4310, longitude: 11.1850, type: RuviaMapMarkerType.pickUp),
      ];

      final platform = await pumpLoadedMap(tester, RuviaAreaMap(markers: markers));

      expect((platform.sources["ruvia-markers"]!["features"] as List).map((feature) => feature["properties"]), [
        {"type": "stopPlace", "order": 0, "label": "Hagenow, Markt"},
        {"type": "virtualStopPlace", "order": 1, "label": "Lange Straße/Ecke Kirchstraße"},
        {"type": "pickUp", "order": 2},
      ]);
      final stopPlaces = platform.layers["ruvia-stop-places"]!;
      expect(stopPlaces.sourceId, "ruvia-markers");
      expect(stopPlaces.filter, [
        "match",
        ["get", "type"],
        ["stopPlace", "virtualStopPlace"],
        true,
        false,
      ]);
      List<Object> byKind(Object stopPlace, Object virtualStopPlace) => [
        "match",
        ["get", "type"],
        "virtualStopPlace",
        virtualStopPlace,
        stopPlace,
      ];
      expect(stopPlaces.properties["circle-radius"], byKind(9, 6));
      expect(stopPlaces.properties["circle-color"], byKind("#2f6db5", "#f9fafc"));
      expect(stopPlaces.properties["circle-stroke-color"], byKind("#f9fafc", "#2f6db5"));
      expect(stopPlaces.properties["circle-stroke-width"], byKind(2, 3));
      final signs = platform.layers["ruvia-stop-place-signs"]!;
      expect(signs.filter, [
        "==",
        ["get", "type"],
        "stopPlace",
      ]);
      expect(signs.properties["text-field"], "H");
      expect(signs.properties["text-color"], "#ffffff");
      expect(signs.properties["text-allow-overlap"], isTrue);
      expect(signs.properties["text-ignore-placement"], isTrue);
      final names = platform.layers["ruvia-stop-place-labels"]!;
      expect(names.filter, [
        "all",
        [
          "match",
          ["get", "type"],
          ["stopPlace", "virtualStopPlace"],
          true,
          false,
        ],
        ["has", "label"],
      ]);
      expect(names.properties["text-field"], ["get", "label"]);
      expect(names.properties["text-color"], "#1d2b4f");
      expect(names.properties["text-halo-color"], "#f9fafc");
      expect(names.properties["text-anchor"], "left");
      expect(names.properties.containsKey("text-allow-overlap"), isFalse);
      final order = platform.layers.keys.toList();
      expect(order.indexOf("ruvia-stop-places"), lessThan(order.indexOf("ruvia-stop-place-signs")));
      expect(order.indexOf("ruvia-stop-place-signs"), lessThan(order.indexOf("ruvia-stop-place-labels")));
      expect(order.indexOf("ruvia-stop-place-labels"), lessThan(order.indexOf("ruvia-markers")));
      expect(order.indexOf("ruvia-areas-outline"), lessThan(order.indexOf("ruvia-stop-places")));
    });

    testWidgets("draws stop places in the dark stop colour in the dark theme", (tester) async {
      const stop = StopPlace(id: "sp-1", name: "Hagenow, Markt", kind: StopPlaceKind.stop, latitude: 53.4321, longitude: 11.1877);

      final platform = await pumpLoadedMap(tester, RuviaAreaMap(markers: [RuviaMapMarker.atStopPlace(stop)]), theme: darkThemeData);

      expect(platform.layers["ruvia-stop-places"]!.properties["circle-color"], [
        "match",
        ["get", "type"],
        "virtualStopPlace",
        "#1a2440",
        "#4a86cf",
      ]);
    });

    testWidgets("marks a stop place without its name when it is not labelled", (tester) async {
      const stop = StopPlace(id: "sp-1", name: "Hagenow, Markt", kind: StopPlaceKind.stop, latitude: 53.4321, longitude: 11.1877);

      final platform = await pumpLoadedMap(tester, RuviaAreaMap(markers: [RuviaMapMarker.atStopPlace(stop, labelled: false)]));

      expect((platform.sources["ruvia-markers"]!["features"] as List).single["properties"], {"type": "stopPlace", "order": 0});
    });

    testWidgets("frames the vehicle with the trip, and again when it moves", (tester) async {
      const pickUp = RuviaMapMarker(latitude: 53.3268, longitude: 11.4999, type: RuviaMapMarkerType.pickUp);
      const dropOff = RuviaMapMarker(latitude: 53.2797, longitude: 11.5647, type: RuviaMapMarkerType.dropOff);
      final platform = await pumpLoadedMap(
        tester,
        const RuviaAreaMap(
          markers: [
            pickUp,
            dropOff,
            RuviaMapMarker(latitude: 53.3500, longitude: 11.4800, type: RuviaMapMarkerType.vehicle),
          ],
        ),
      );

      expect(platform.cameraMoves.last[1], [
        [closeTo(53.2797, 1e-9), closeTo(11.4800, 1e-9)],
        [closeTo(53.3500, 1e-9), closeTo(11.5647, 1e-9)],
      ]);

      await pumpComponent(
        tester,
        sized(
          const RuviaAreaMap(
            markers: [
              pickUp,
              dropOff,
              RuviaMapMarker(latitude: 53.3300, longitude: 11.4900, type: RuviaMapMarkerType.vehicle),
            ],
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(platform.cameraMoves.last[1], [
        [closeTo(53.2797, 1e-9), closeTo(11.4900, 1e-9)],
        [closeTo(53.3300, 1e-9), closeTo(11.5647, 1e-9)],
      ]);
    });

    testWidgets("writes each vehicle's label to its right in ink on the surface colour, above every marker, and makes other labels give way", (tester) async {
      const vehicle = RuviaMapMarker(latitude: 53.3000, longitude: 11.5300, type: RuviaMapMarkerType.vehicle, label: "LUP-RB 101");

      final platform = await pumpLoadedMap(tester, const RuviaAreaMap(markers: [vehicle]));

      final labels = platform.layers["ruvia-marker-labels"]!;
      expect(labels.sourceId, "ruvia-markers");
      expect(labels.filter, [
        "all",
        ["has", "label"],
        [
          "match",
          ["get", "type"],
          ["stopPlace", "virtualStopPlace", "pickUp", "dropOff"],
          false,
          true,
        ],
      ]);
      expect(labels.properties["text-field"], ["get", "label"]);
      expect(labels.properties["text-font"], ["Noto Sans Bold"]);
      expect(labels.properties["text-size"], 13);
      expect(labels.properties["text-color"], "#1d2b4f");
      expect(labels.properties["text-halo-color"], "#f9fafc");
      expect(labels.properties["text-halo-width"], 2);
      expect(labels.properties["text-anchor"], "left");
      expect(labels.properties["text-offset"], [
        "literal",
        [1.7, 0],
      ]);
      expect(labels.properties["text-allow-overlap"], isTrue);
      expect(labels.properties.containsKey("text-ignore-placement"), isFalse);
      final layerIds = platform.layers.keys.toList();
      expect(layerIds.sublist(layerIds.length - 2), ["ruvia-marker-labels", "ruvia-marker-hits"]);
    });

    testWidgets("writes the labels of a trip's stops below the vehicles', the first stop's where they overlap", (tester) async {
      const pickUp = RuviaMapMarker(latitude: 53.3268, longitude: 11.4999, type: RuviaMapMarkerType.pickUp, label: "07:30 Uhr");
      const dropOff = RuviaMapMarker(latitude: 53.3270, longitude: 11.5001, type: RuviaMapMarkerType.dropOff, label: "07:33 Uhr");

      final platform = await pumpLoadedMap(tester, const RuviaAreaMap(markers: [pickUp, dropOff]));

      final labels = platform.layers["ruvia-trip-labels"]!;
      expect(labels.sourceId, "ruvia-markers");
      expect(labels.filter, [
        "all",
        ["has", "label"],
        [
          "match",
          ["get", "type"],
          ["pickUp", "dropOff"],
          true,
          false,
        ],
      ]);
      expect(labels.properties["text-field"], ["get", "label"]);
      expect(labels.properties["text-font"], ["Noto Sans Bold"]);
      expect(labels.properties["text-size"], 13);
      expect(labels.properties["text-color"], "#1d2b4f");
      expect(labels.properties["text-halo-color"], "#f9fafc");
      expect(labels.properties["text-halo-width"], 2);
      expect(labels.properties["text-anchor"], "left");
      expect(labels.properties["text-offset"], [
        "literal",
        [1.1, 0],
      ]);
      expect(labels.properties["symbol-sort-key"], ["get", "order"]);
      expect(labels.properties.containsKey("text-allow-overlap"), isFalse);
      expect(labels.properties.containsKey("text-ignore-placement"), isFalse);
      final layerIds = platform.layers.keys.toList();
      expect(layerIds.indexOf("ruvia-vehicles-alert"), lessThan(layerIds.indexOf("ruvia-trip-labels")));
      expect(layerIds.indexOf("ruvia-trip-labels"), lessThan(layerIds.indexOf("ruvia-marker-labels")));
    });

    testWidgets("lets only markers with an id take taps, on one unseen layer above every marker", (tester) async {
      final platform = await pumpLoadedMap(
        tester,
        const RuviaAreaMap(
          markers: [RuviaMapMarker(latitude: 53.3000, longitude: 11.5300, type: RuviaMapMarkerType.vehicleCalm, id: "shift-1")],
        ),
      );

      expect(platform.interactiveLayers, ["ruvia-marker-hits"]);
      final hits = platform.layers["ruvia-marker-hits"]!;
      expect(hits.sourceId, "ruvia-markers");
      expect(hits.filter, ["has", "tappable"]);
      expect(hits.properties["circle-radius"], 16);
      expect(hits.properties["circle-opacity"], 0);
      expect(platform.layers.keys.last, "ruvia-marker-hits");
    });

    testWidgets("hands the id of a tapped marker to onMarkerTap, and nothing for a tap on another layer", (tester) async {
      final tapped = <String>[];
      final platform = await pumpLoadedMap(
        tester,
        RuviaAreaMap(
          markers: const [RuviaMapMarker(latitude: 53.3000, longitude: 11.5300, type: RuviaMapMarkerType.vehicleCalm, id: "shift-1")],
          onMarkerTap: tapped.add,
        ),
      );

      platform.tapFeature("shift-1", const LatLng(53.3000, 11.5300), layerId: "ruvia-marker-hits");
      platform.tapFeature("other", const LatLng(53.3000, 11.5300), layerId: "ruvia-markers");

      expect(tapped, ["shift-1"]);
    });

    testWidgets("ignores a tap on a marker when it has no onMarkerTap", (tester) async {
      final platform = await pumpLoadedMap(
        tester,
        const RuviaAreaMap(
          markers: [RuviaMapMarker(latitude: 53.3000, longitude: 11.5300, type: RuviaMapMarkerType.vehicleCalm, id: "shift-1")],
        ),
      );

      platform.tapFeature("shift-1", const LatLng(53.3000, 11.5300), layerId: "ruvia-marker-hits");
      await tester.pump();

      expect(tester.takeException(), isNull);
    });

    testWidgets("shows a marker's new label where the marker stays", (tester) async {
      const renamed = RuviaMapMarker(latitude: 53.3000, longitude: 11.5300, type: RuviaMapMarkerType.vehicle, label: "LUP-RB 102");
      final platform = await pumpLoadedMap(
        tester,
        const RuviaAreaMap(
          markers: [RuviaMapMarker(latitude: 53.3000, longitude: 11.5300, type: RuviaMapMarkerType.vehicle, label: "LUP-RB 101")],
        ),
      );

      await pumpComponent(tester, sized(const RuviaAreaMap(markers: [renamed])));
      await tester.pumpAndSettle();

      expect(platform.sources["ruvia-markers"], markersFeatureCollection([renamed]));
    });

    testWidgets("frames labelled markers with room for their labels on the right", (tester) async {
      final platform = await pumpLoadedMap(
        tester,
        const RuviaAreaMap(
          markers: [
            RuviaMapMarker(latitude: 53.3500, longitude: 11.4800, type: RuviaMapMarkerType.vehicle, label: "LUP-RB 101"),
            RuviaMapMarker(latitude: 53.3000, longitude: 11.5300, type: RuviaMapMarkerType.vehicle, label: "LUP-RB 102"),
          ],
        ),
      );

      expect(platform.cameraMoves.last.sublist(2), [32.0, 32.0, 128.0, 64.0]);
    });

    testWidgets("frames labelled stop places with room for their longest name on the right", (tester) async {
      final platform = await pumpLoadedMap(
        tester,
        RuviaAreaMap(
          markers: [
            RuviaMapMarker.atStopPlace(const StopPlace(id: "s-1", name: "Parchim, Bahnhof", kind: StopPlaceKind.stop, latitude: 53.4310, longitude: 11.8480)),
            RuviaMapMarker.atStopPlace(const StopPlace(id: "s-2", name: "Markt", kind: StopPlaceKind.stop, latitude: 53.4250, longitude: 11.8470)),
          ],
        ),
      );

      // 16 characters of 7 px and the gap of 14 px beside the frame's 32 px.
      expect(platform.cameraMoves.last.sublist(2), [32.0, 32.0, 158.0, 64.0]);
    });

    testWidgets("keeps the room for a very long name to what a phone's map can spare", (tester) async {
      final platform = await pumpLoadedMap(
        tester,
        RuviaAreaMap(
          markers: [
            RuviaMapMarker.atStopPlace(
              const StopPlace(id: "s-1", name: "Ludwigslust, Schloss, Haupteingang am Bassin", kind: StopPlaceKind.stop, latitude: 53.33, longitude: 11.49),
            ),
            RuviaMapMarker.atStopPlace(const StopPlace(id: "s-2", name: "Markt", kind: StopPlaceKind.stop, latitude: 53.32, longitude: 11.50)),
          ],
        ),
      );

      expect(platform.cameraMoves.last.sublist(2), [32.0, 32.0, 192.0, 64.0]);
    });

    testWidgets("frames markers without labels with no room for them", (tester) async {
      final platform = await pumpLoadedMap(
        tester,
        const RuviaAreaMap(
          markers: [
            RuviaMapMarker(latitude: 53.3500, longitude: 11.4800, type: RuviaMapMarkerType.vehicle),
            RuviaMapMarker(latitude: 53.3000, longitude: 11.5300, type: RuviaMapMarkerType.vehicle),
          ],
        ),
      );

      expect(platform.cameraMoves.last.sublist(2), [32.0, 32.0, 32.0, 64.0]);
    });

    testWidgets("with a frame key, keeps its view while markers move, and frames them again when the key changes", (tester) async {
      const pickUp = RuviaMapMarker(latitude: 53.3268, longitude: 11.4999, type: RuviaMapMarkerType.pickUp);
      const moved = RuviaMapMarker(latitude: 53.3300, longitude: 11.4900, type: RuviaMapMarkerType.vehicle);
      final platform = await pumpLoadedMap(
        tester,
        const RuviaAreaMap(
          frameKey: "vehicles",
          markers: [
            pickUp,
            RuviaMapMarker(latitude: 53.3500, longitude: 11.4800, type: RuviaMapMarkerType.vehicle),
          ],
        ),
      );
      final moves = platform.cameraMoves.length;

      await pumpComponent(tester, sized(const RuviaAreaMap(frameKey: "vehicles", markers: [pickUp, moved])));
      await tester.pumpAndSettle();

      expect(platform.sources["ruvia-markers"], markersFeatureCollection([pickUp, moved]));
      expect(platform.cameraMoves, hasLength(moves));

      await pumpComponent(tester, sized(const RuviaAreaMap(frameKey: "ride", markers: [pickUp, moved])));
      await tester.pumpAndSettle();

      expect(platform.cameraMoves, hasLength(moves + 1));
      expect(platform.cameraMoves.last[1], [
        [closeTo(53.3268, 1e-9), closeTo(11.4900, 1e-9)],
        [closeTo(53.3300, 1e-9), closeTo(11.4999, 1e-9)],
      ]);
    });

    group("with a marker glide", () {
      const glide = Duration(seconds: 10);
      const vehicle = RuviaMapMarker(latitude: 53.3300, longitude: 11.4900, type: RuviaMapMarkerType.vehicleCalm, label: "LUP-RB 101", id: "shift-101");
      // 111 m north, then 111 m east of there.
      const north = RuviaMapMarker(latitude: 53.3310, longitude: 11.4900, type: RuviaMapMarkerType.vehicleCalm, label: "LUP-RB 101", id: "shift-101");
      const east = RuviaMapMarker(latitude: 53.3310, longitude: 11.4910, type: RuviaMapMarkerType.vehicleCalm, label: "LUP-RB 101", id: "shift-101");

      List<(double, double)> shownPlaces(RecordingMapPlatform platform) => [
        for (final feature in (platform.sources["ruvia-markers"]!["features"] as List).cast<Map<String, dynamic>>())
          (((feature["geometry"] as Map)["coordinates"] as List)[1] as double, ((feature["geometry"] as Map)["coordinates"] as List)[0] as double),
      ];

      Future<void> moveTo(WidgetTester tester, List<RuviaMapMarker> markers, {Duration markerGlide = glide}) async {
        await pumpComponent(tester, sized(RuviaAreaMap(frameKey: "vehicles", markerGlide: markerGlide, markers: markers)));
        await tester.pump();
      }

      testWidgets("glides a vehicle that moves from where it showed to its new place, at an even pace over the glide's time", (tester) async {
        final platform = await pumpLoadedMap(tester, const RuviaAreaMap(frameKey: "vehicles", markerGlide: glide, markers: [vehicle]));

        await moveTo(tester, const [north]);
        expect(shownPlaces(platform).single.$1, closeTo(53.3300, 1e-9));

        await tester.pump(const Duration(seconds: 5));
        expect(shownPlaces(platform).single.$1, closeTo(53.3305, 1e-9));
        expect(shownPlaces(platform).single.$2, closeTo(11.4900, 1e-9));

        await tester.pump(const Duration(seconds: 6));
        expect(platform.sources["ruvia-markers"], markersFeatureCollection([north]));
        expect(tester.hasRunningAnimations, isFalse);
      });

      testWidgets("points a gliding vehicle the way its new place gives, all along its glide", (tester) async {
        final platform = await pumpLoadedMap(tester, const RuviaAreaMap(frameKey: "vehicles", markerGlide: glide, markers: [vehicle]));

        await moveTo(tester, const [
          RuviaMapMarker(latitude: 53.3310, longitude: 11.4900, type: RuviaMapMarkerType.vehicleCalm, label: "LUP-RB 101", id: "shift-101", heading: 2),
        ]);
        await tester.pump(const Duration(seconds: 5));

        final shown = (platform.sources["ruvia-markers"]!["features"] as List).single;
        expect((shown["geometry"]["coordinates"] as List)[1], closeTo(53.3305, 1e-9));
        expect(shown["properties"]["heading"], 2);
        await tester.pump(glide);
      });

      testWidgets("shows a glide's way about ten times a second, not at every frame", (tester) async {
        final platform = await pumpLoadedMap(tester, const RuviaAreaMap(frameKey: "vehicles", markerGlide: glide, markers: [vehicle]));
        await moveTo(tester, const [north]);
        final updates = platform.sourceUpdates.where((source) => source == "ruvia-markers").length;

        for (var frame = 0; frame < 60; frame++) {
          await tester.pump(const Duration(milliseconds: 16));
        }

        expect(platform.sourceUpdates.where((source) => source == "ruvia-markers").length - updates, inInclusiveRange(9, 10));
        await tester.pump(glide);
      });

      testWidgets("asks Flutter for no frame while a vehicle glides, as only the map's markers move", (tester) async {
        final platform = await pumpLoadedMap(tester, const RuviaAreaMap(frameKey: "vehicles", markerGlide: glide, markers: [vehicle]));
        await moveTo(tester, const [north]);
        final updates = platform.sourceUpdates.where((source) => source == "ruvia-markers").length;

        await tester.pump(const Duration(milliseconds: 250));

        expect(tester.hasRunningAnimations, isFalse);
        expect(tester.binding.hasScheduledFrame, isFalse);
        expect(platform.sourceUpdates.where((source) => source == "ruvia-markers").length - updates, 2);
        await tester.pump(glide);
      });

      testWidgets("glides on from where the vehicle shows when it moves again during a glide", (tester) async {
        final platform = await pumpLoadedMap(tester, const RuviaAreaMap(frameKey: "vehicles", markerGlide: glide, markers: [vehicle]));
        await moveTo(tester, const [north]);
        await tester.pump(const Duration(seconds: 5));

        await moveTo(tester, const [east]);
        expect(shownPlaces(platform).single.$1, closeTo(53.3305, 1e-9));
        expect(shownPlaces(platform).single.$2, closeTo(11.4900, 1e-9));

        await tester.pump(const Duration(seconds: 5));
        expect(shownPlaces(platform).single.$1, closeTo(53.33075, 1e-9));
        expect(shownPlaces(platform).single.$2, closeTo(11.4905, 1e-9));

        await tester.pump(const Duration(seconds: 5));
        expect(platform.sources["ruvia-markers"], markersFeatureCollection([east]));
      });

      testWidgets("keeps a glide going when only the vehicle's label changes", (tester) async {
        const late = RuviaMapMarker(
          latitude: 53.3310,
          longitude: 11.4900,
          type: RuviaMapMarkerType.vehicleWarning,
          label: "LUP-RB 101 · +4 Min.",
          id: "shift-101",
        );
        final platform = await pumpLoadedMap(tester, const RuviaAreaMap(frameKey: "vehicles", markerGlide: glide, markers: [vehicle]));
        await moveTo(tester, const [north]);
        await tester.pump(const Duration(seconds: 5));

        await moveTo(tester, const [late]);
        await tester.pump(const Duration(milliseconds: 2500));

        expect(shownPlaces(platform).single.$1, closeTo(53.33075, 1e-9));
        final feature = (platform.sources["ruvia-markers"]!["features"] as List).single as Map;
        expect((feature["properties"] as Map)["label"], "LUP-RB 101 · +4 Min.");
        await tester.pump(glide);
      });

      testWidgets("moves a marker without an id, and a vehicle that moves farther than 2 km, at once", (tester) async {
        const pickUp = RuviaMapMarker(latitude: 53.3268, longitude: 11.4999, type: RuviaMapMarkerType.pickUp);
        const pickUpMoved = RuviaMapMarker(latitude: 53.3270, longitude: 11.4999, type: RuviaMapMarkerType.pickUp);
        // 2.2 km north.
        const far = RuviaMapMarker(latitude: 53.3500, longitude: 11.4900, type: RuviaMapMarkerType.vehicleCalm, label: "LUP-RB 101", id: "shift-101");
        final platform = await pumpLoadedMap(tester, const RuviaAreaMap(frameKey: "vehicles", markerGlide: glide, markers: [pickUp, vehicle]));

        await moveTo(tester, const [pickUpMoved, far]);

        expect(platform.sources["ruvia-markers"], markersFeatureCollection([pickUpMoved, far]));
        expect(tester.hasRunningAnimations, isFalse);
      });

      testWidgets("glides a vehicle that moves 1.7 km east, as a degree east is shorter than a degree north there", (tester) async {
        const east = RuviaMapMarker(latitude: 53.3300, longitude: 11.5150, type: RuviaMapMarkerType.vehicleCalm, label: "LUP-RB 101", id: "shift-101");
        final platform = await pumpLoadedMap(tester, const RuviaAreaMap(frameKey: "vehicles", markerGlide: glide, markers: [vehicle]));

        await moveTo(tester, const [east]);
        await tester.pump(const Duration(seconds: 5));

        expect(shownPlaces(platform).single.$2, closeTo(11.5025, 1e-9));
        await tester.pump(glide);
      });

      testWidgets("starts no glide for a vehicle that stays where it is", (tester) async {
        const late = RuviaMapMarker(
          latitude: 53.3300,
          longitude: 11.4900,
          type: RuviaMapMarkerType.vehicleWarning,
          label: "LUP-RB 101 · +4 Min.",
          id: "shift-101",
        );
        final platform = await pumpLoadedMap(tester, const RuviaAreaMap(frameKey: "vehicles", markerGlide: glide, markers: [vehicle]));

        await moveTo(tester, const [late]);

        expect(platform.sources["ruvia-markers"], markersFeatureCollection([late]));
        expect(tester.hasRunningAnimations, isFalse);
      });

      testWidgets("puts a gliding vehicle at its new place when the glide's time drops to zero", (tester) async {
        final platform = await pumpLoadedMap(tester, const RuviaAreaMap(frameKey: "vehicles", markerGlide: glide, markers: [vehicle]));
        await moveTo(tester, const [north]);
        await tester.pump(const Duration(seconds: 2));

        await moveTo(tester, const [north], markerGlide: Duration.zero);

        expect(platform.sources["ruvia-markers"], markersFeatureCollection([north]));
        expect(tester.hasRunningAnimations, isFalse);
      });

      testWidgets("moves every marker at once while the system turns animations off", (tester) async {
        await pumpComponent(
          tester,
          sized(
            const MediaQuery(
              data: MediaQueryData(disableAnimations: true),
              child: RuviaAreaMap(frameKey: "vehicles", markerGlide: glide, markers: [vehicle]),
            ),
          ),
        );
        await tester.pump();
        final platform = platforms.single..loadStyle();
        await tester.pumpAndSettle();

        await pumpComponent(
          tester,
          sized(
            const MediaQuery(
              data: MediaQueryData(disableAnimations: true),
              child: RuviaAreaMap(frameKey: "vehicles", markerGlide: glide, markers: [north]),
            ),
          ),
        );
        await tester.pump();

        expect(platform.sources["ruvia-markers"], markersFeatureCollection([north]));
        expect(tester.hasRunningAnimations, isFalse);
      });

      testWidgets("moves every marker at once without a glide, in one update of the map", (tester) async {
        final platform = await pumpLoadedMap(tester, const RuviaAreaMap(frameKey: "vehicles", markers: [vehicle]));
        final updates = platform.sourceUpdates.where((source) => source == "ruvia-markers").length;

        await moveTo(tester, const [north], markerGlide: Duration.zero);
        await tester.pump(const Duration(seconds: 1));

        expect(platform.sources["ruvia-markers"], markersFeatureCollection([north]));
        expect(platform.sourceUpdates.where((source) => source == "ruvia-markers").length - updates, 1);
      });
    });

    testWidgets("with a frame key, frames the first shapes that come after it showed none", (tester) async {
      final platform = await pumpLoadedMap(tester, const RuviaAreaMap(frameKey: "vehicles"));

      await pumpComponent(tester, sized(const RuviaAreaMap(frameKey: "vehicles", areas: [parchim])));
      await tester.pumpAndSettle();

      expect(platform.cameraMoves, hasLength(1));
      expect((platform.cameraMoves.single[1] as List).first, [closeTo(53.40, 1e-9), closeTo(11.78, 1e-9)]);

      await pumpComponent(tester, sized(const RuviaAreaMap(frameKey: "vehicles", areas: [bowTie])));
      await tester.pumpAndSettle();

      expect(platform.cameraMoves, hasLength(1));
    });

    testWidgets("frames a trip's pick-up and drop-off together", (tester) async {
      final platform = await pumpLoadedMap(
        tester,
        const RuviaAreaMap(
          markers: [
            RuviaMapMarker(latitude: 53.3268, longitude: 11.4999, type: RuviaMapMarkerType.pickUp),
            RuviaMapMarker(latitude: 53.2797, longitude: 11.5647, type: RuviaMapMarkerType.dropOff),
          ],
        ),
      );

      expect(platform.cameraMoves.last, [
        "newLatLngBounds",
        [
          [closeTo(53.2797, 1e-9), closeTo(11.4999, 1e-9)],
          [closeTo(53.3268, 1e-9), closeTo(11.5647, 1e-9)],
        ],
        32.0,
        32.0,
        32.0,
        64.0,
      ]);
    });

    testWidgets("frames a single place at street level", (tester) async {
      final platform = await pumpLoadedMap(
        tester,
        const RuviaAreaMap(markers: [RuviaMapMarker(latitude: 53.3268, longitude: 11.4999, type: RuviaMapMarkerType.pickUp)]),
      );

      expect(platform.cameraMoves.last, [
        "newLatLngZoom",
        [closeTo(53.3268, 1e-9), closeTo(11.4999, 1e-9)],
        16.0,
      ]);
    });

    testWidgets("shows new markers without a new style, and frames them", (tester) async {
      const pickUp = RuviaMapMarker(latitude: 53.3268, longitude: 11.4999, type: RuviaMapMarkerType.pickUp);
      const dropOff = RuviaMapMarker(latitude: 53.2797, longitude: 11.5647, type: RuviaMapMarkerType.dropOff);
      final platform = await pumpLoadedMap(tester, const RuviaAreaMap(markers: [pickUp]));

      await pumpComponent(tester, sized(const RuviaAreaMap(markers: [pickUp, dropOff])));
      await tester.pumpAndSettle();

      expect(platform.sources["ruvia-markers"], markersFeatureCollection([pickUp, dropOff]));
      expect(platform.cameraMoves.last.first, "newLatLngBounds");
    });

    testWidgets("draws a road route in the route colour on a band of the surface, with arrowheads along it that point its way", (tester) async {
      const route = RuviaMapRoute(
        path: [
          RuviaMapPoint(latitude: 53.4284, longitude: 11.8478),
          RuviaMapPoint(latitude: 53.4301, longitude: 11.8512),
          RuviaMapPoint(latitude: 53.45, longitude: 11.88),
        ],
      );

      final platform = await pumpLoadedMap(tester, const RuviaAreaMap(routes: [route]));

      expect(platform.sources["ruvia-routes"], routesFeatureCollection([route]));
      final band = platform.layers["ruvia-route-band"]!;
      expect(band.sourceId, "ruvia-routes");
      expect(band.filter, isNull);
      expect(band.properties["line-color"], "#f9fafc");
      expect(band.properties["line-width"], [
        "match",
        ["get", "type"],
        "straight",
        7.0,
        10.0,
      ]);
      expect(band.properties["line-cap"], "round");
      expect(band.properties["line-join"], "round");
      final line = platform.layers["ruvia-route"]!;
      expect(line.sourceId, "ruvia-routes");
      expect(line.filter, [
        "==",
        ["get", "type"],
        "road",
      ]);
      expect(line.properties["line-color"], "#1d2b4f");
      expect(line.properties["line-width"], 6.0);
      expect(line.properties["line-cap"], "round");
      expect(line.properties["line-join"], "round");
      expect(line.properties, isNot(contains("line-dasharray")));
      final arrows = platform.layers["ruvia-route-arrows"]!;
      expect(arrows.sourceId, "ruvia-routes");
      expect(arrows.filter, isNull);
      expect(arrows.properties["symbol-placement"], "line");
      expect(arrows.properties["symbol-spacing"], 80.0);
      expect(arrows.properties["icon-image"], "ruvia-route-arrow");
      expect(arrows.properties["icon-keep-upright"], false);
      expect(arrows.properties["icon-rotation-alignment"], "map");
      expect(arrows.properties["icon-allow-overlap"], true);
      expect(arrows.properties["icon-ignore-placement"], true);
      final arrow = platform.images["ruvia-route-arrow"]!;
      expect(arrow.bytes, routeArrowPng(fill: const Color(0xFF1D2B4F), outline: const Color(0xFFF9FAFC), pixelRatio: 3));
      expect(arrow.sdf, false);
      expect(arrow.pixelRatio, 3.0);
      expect(platform.interactiveLayers, isNot(contains(anyOf("ruvia-route-band", "ruvia-route", "ruvia-route-straight", "ruvia-route-arrows"))));
    });

    testWidgets("draws a straight route dotted in the route colour on a narrower band, with the same arrowheads", (tester) async {
      final route = RuviaMapRoute.ofTrip(
        pickUp: const RuviaMapPoint(latitude: 53.3292, longitude: 11.4973),
        dropOff: const RuviaMapPoint(latitude: 53.2797, longitude: 11.5647),
      );

      final platform = await pumpLoadedMap(tester, RuviaAreaMap(routes: [route]));

      expect((platform.sources["ruvia-routes"]!["features"] as List).single["properties"], {"type": "straight"});
      final dots = platform.layers["ruvia-route-straight"]!;
      expect(dots.sourceId, "ruvia-routes");
      expect(dots.filter, [
        "==",
        ["get", "type"],
        "straight",
      ]);
      expect(dots.properties["line-color"], "#1d2b4f");
      expect(dots.properties["line-width"], 4.0);
      expect(dots.properties["line-cap"], "round");
      expect(dots.properties["line-dasharray"], [0, 2.5]);
      expect(platform.layers["ruvia-route-arrows"]!.filter, isNull);
    });

    testWidgets("draws a route above the areas' outlines, below their labels and below every marker", (tester) async {
      final route = RuviaMapRoute.ofTrip(
        pickUp: const RuviaMapPoint(latitude: 53.42, longitude: 11.82),
        dropOff: const RuviaMapPoint(latitude: 53.45, longitude: 11.88),
      );

      final platform = await pumpLoadedMap(tester, RuviaAreaMap(areas: [parchim], routes: [route]));

      final layerIds = platform.layers.keys.toList();
      expect(layerIds.sublist(layerIds.indexOf("ruvia-route-band"), layerIds.indexOf("ruvia-route-arrows") + 1), [
        "ruvia-route-band",
        "ruvia-route",
        "ruvia-route-straight",
        "ruvia-route-arrows",
      ]);
      expect(layerIds.indexOf("ruvia-route-band"), greaterThan(layerIds.indexOf("ruvia-areas-faulty-outline")));
      expect(layerIds.indexOf("ruvia-route-arrows"), lessThan(layerIds.indexOf("ruvia-area-labels")));
      expect(layerIds.indexOf("ruvia-route-arrows"), lessThan(layerIds.indexOf("ruvia-stop-places")));
      expect(layerIds.indexOf("ruvia-route-arrows"), lessThan(layerIds.indexOf("ruvia-markers")));
    });

    testWidgets("draws a route in the dark theme's light route colour on a band of its navy surface", (tester) async {
      final route = RuviaMapRoute.ofTrip(
        pickUp: const RuviaMapPoint(latitude: 53.42, longitude: 11.82),
        dropOff: const RuviaMapPoint(latitude: 53.45, longitude: 11.88),
      );

      final platform = await pumpLoadedMap(tester, RuviaAreaMap(routes: [route]), theme: darkThemeData);

      expect(platform.layers["ruvia-route"]!.properties["line-color"], "#eef1f6");
      expect(platform.layers["ruvia-route-band"]!.properties["line-color"], "#1a2440");
      expect(platform.images["ruvia-route-arrow"]!.bytes, routeArrowPng(fill: const Color(0xFFEEF1F6), outline: const Color(0xFF1A2440), pixelRatio: 3));
    });

    testWidgets("frames a route's roads with the trip's ends, where the roads go beyond them", (tester) async {
      const pickUp = RuviaMapMarker(latitude: 53.3292, longitude: 11.4973, type: RuviaMapMarkerType.pickUp);
      const dropOff = RuviaMapMarker(latitude: 53.4256, longitude: 11.8486, type: RuviaMapMarkerType.dropOff);
      const route = RuviaMapRoute(
        path: [
          RuviaMapPoint(latitude: 53.3292, longitude: 11.4973),
          RuviaMapPoint(latitude: 53.2900, longitude: 11.6200),
          RuviaMapPoint(latitude: 53.4400, longitude: 11.8600),
          RuviaMapPoint(latitude: 53.4256, longitude: 11.8486),
        ],
      );

      final platform = await pumpLoadedMap(tester, const RuviaAreaMap(markers: [pickUp, dropOff], routes: [route]));

      expect(platform.cameraMoves.last[1], [
        [closeTo(53.29, 1e-9), closeTo(11.4973, 1e-9)],
        [closeTo(53.44, 1e-9), closeTo(11.86, 1e-9)],
      ]);
    });

    testWidgets("shows a route that comes after the trip's ends without a new style, and frames it", (tester) async {
      const pickUp = RuviaMapMarker(latitude: 53.3292, longitude: 11.4973, type: RuviaMapMarkerType.pickUp);
      const dropOff = RuviaMapMarker(latitude: 53.4256, longitude: 11.8486, type: RuviaMapMarkerType.dropOff);
      const route = RuviaMapRoute(
        path: [
          RuviaMapPoint(latitude: 53.3292, longitude: 11.4973),
          RuviaMapPoint(latitude: 53.2900, longitude: 11.6200),
          RuviaMapPoint(latitude: 53.4256, longitude: 11.8486),
        ],
      );
      final platform = await pumpLoadedMap(tester, const RuviaAreaMap(markers: [pickUp, dropOff]));

      await pumpComponent(tester, sized(const RuviaAreaMap(markers: [pickUp, dropOff], routes: [route])));
      await tester.pumpAndSettle();

      expect(platform.styles, hasLength(1));
      expect(platform.sources["ruvia-routes"], routesFeatureCollection([route]));
      expect(platform.cameraMoves.last[1], [
        [closeTo(53.29, 1e-9), closeTo(11.4973, 1e-9)],
        [closeTo(53.4256, 1e-9), closeTo(11.8486, 1e-9)],
      ]);
    });

    testWidgets("shows a route that comes while the style's layers are being added", (tester) async {
      final route = RuviaMapRoute.ofTrip(
        pickUp: const RuviaMapPoint(latitude: 53.42, longitude: 11.82),
        dropOff: const RuviaMapPoint(latitude: 53.45, longitude: 11.88),
      );
      await pumpComponent(tester, sized(const RuviaAreaMap()));
      await tester.pump();
      final platform = platforms.single..holdSources = Completer<void>();
      platform.loadStyle();
      await tester.pump();

      await pumpComponent(tester, sized(RuviaAreaMap(routes: [route])));
      platform.holdSources!.complete();
      await tester.pumpAndSettle();

      expect(platform.sources["ruvia-routes"], routesFeatureCollection([route]));
    });

    testWidgets("says where its centre is, and its zoom, whenever it comes to rest", (tester) async {
      final centres = <RuviaMapPoint>[];
      final zooms = <double>[];
      final platform = await pumpLoadedMap(
        tester,
        RuviaAreaMap(
          onCenterIdle: (center, zoom) {
            centres.add(center);
            zooms.add(zoom);
          },
        ),
      );

      expect(tester.widget<MapLibreMap>(find.byType(MapLibreMap)).trackCameraPosition, isTrue);
      platform.restCamera(const CameraPosition(target: LatLng(53.3268, 11.4999), zoom: 16));
      platform.restCamera(const CameraPosition(target: LatLng(53.2797, 11.5647), zoom: 15));
      await tester.pump();

      expect(centres.map((centre) => [centre.latitude, centre.longitude]), [
        [closeTo(53.3268, 1e-9), closeTo(11.4999, 1e-9)],
        [closeTo(53.2797, 1e-9), closeTo(11.5647, 1e-9)],
      ]);
      expect(zooms, [16, 15]);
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

    testWidgets("sends only the markers again when a vehicle moves, not the areas, points and routes", (tester) async {
      const vehicle = RuviaMapMarker(latitude: 53.42, longitude: 11.85, type: RuviaMapMarkerType.vehicleCalm, id: "shift-1");
      const moved = RuviaMapMarker(latitude: 53.43, longitude: 11.86, type: RuviaMapMarkerType.vehicleCalm, id: "shift-1");
      const route = RuviaMapRoute(path: [RuviaMapPoint(latitude: 53.41, longitude: 11.80), RuviaMapPoint(latitude: 53.45, longitude: 11.88)]);
      final platform = await pumpLoadedMap(
        tester,
        const RuviaAreaMap(frameKey: "vehicles", areas: [parchim], points: [crossing], markers: [vehicle], routes: [route]),
      );
      final updates = platform.sourceUpdates.length;

      await pumpComponent(tester, sized(const RuviaAreaMap(frameKey: "vehicles", areas: [parchim], points: [crossing], markers: [moved], routes: [route])));
      await tester.pumpAndSettle();

      expect(platform.sourceUpdates.skip(updates), ["ruvia-markers"]);
      expect(platform.sources["ruvia-markers"], markersFeatureCollection([moved]));
    });

    testWidgets("sends the areas again when they change, and leaves the markers be", (tester) async {
      const vehicle = RuviaMapMarker(latitude: 53.42, longitude: 11.85, type: RuviaMapMarkerType.vehicleCalm, id: "shift-1");
      final platform = await pumpLoadedMap(tester, const RuviaAreaMap(frameKey: "vehicles", areas: [parchim], markers: [vehicle]));
      final updates = platform.sourceUpdates.length;

      await pumpComponent(tester, sized(const RuviaAreaMap(frameKey: "vehicles", areas: [parchim, bowTie], markers: [vehicle])));
      await tester.pumpAndSettle();

      expect(platform.sourceUpdates.skip(updates), ["ruvia-areas-mask", "ruvia-areas", "ruvia-area-outlines", "ruvia-area-labels"]);
      expect(platform.sources["ruvia-areas"], areasFeatureCollection([parchim, bowTie]));
    });

    testWidgets("sends nothing again when the same shapes come anew", (tester) async {
      const vehicle = RuviaMapMarker(latitude: 53.42, longitude: 11.85, type: RuviaMapMarkerType.vehicleCalm, id: "shift-1");
      final platform = await pumpLoadedMap(tester, const RuviaAreaMap(frameKey: "vehicles", areas: [parchim], markers: [vehicle]));
      final updates = platform.sourceUpdates.length;

      await pumpComponent(
        tester,
        sized(
          RuviaAreaMap(
            frameKey: "vehicles",
            areas: [RuviaMapArea(geometry: Map.of(parchim.geometry))],
            markers: const [RuviaMapMarker(latitude: 53.42, longitude: 11.85, type: RuviaMapMarkerType.vehicleCalm, id: "shift-1")],
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(platform.sourceUpdates.skip(updates), isEmpty);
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
      // A faulty area alone cuts nothing out, so nothing is dimmed any more.
      expect(platform.sources["ruvia-areas-mask"]!["features"], isEmpty);
      expect((platform.cameraMoves.last[1] as List).first, [closeTo(53.38, 1e-9), closeTo(11.98, 1e-9)]);
    });

    testWidgets("loads OpenFreeMap's Fiord and draws in the dark colours when the theme turns dark", (tester) async {
      final platform = await pumpLoadedMap(tester, const RuviaAreaMap(areas: [parchim]));

      await pumpComponent(tester, sized(const RuviaAreaMap(areas: [parchim])), theme: darkThemeData);
      // Past the middle of the theme's animation: the map has asked for the dark style,
      // while the colours of the theme are still on their way from light to dark.
      await tester.pump(const Duration(milliseconds: 150));
      platform.loadStyle();
      await tester.pump();
      await tester.pumpAndSettle();

      expect(platform.styles, ["https://tiles.openfreemap.org/styles/positron", "https://tiles.openfreemap.org/styles/fiord"]);
      expect(platform.layers["ruvia-areas-mask"]!.properties["fill-color"], "#060a14");
      expect(platform.layers["ruvia-areas-mask"]!.properties["fill-opacity"], 0.45);
      expect(platform.layers["ruvia-areas-faulty-fill"]!.properties["fill-color"], "#e8806a");
      expect(platform.layers["ruvia-areas-outline"]!.properties["line-color"], "#8fd3b6");
      expect(platform.images["ruvia-route-arrow"]!.bytes, routeArrowPng(fill: const Color(0xFFEEF1F6), outline: const Color(0xFF1A2440), pixelRatio: 3));
    });
  });

  group("accessibility", () {
    testWidgets("passes the accessibility checks in light and dark, and with text at 200 %", (tester) async {
      addTearDown(useMapPlaceholder());

      await expectAccessibleInEveryMode(tester, (theme) => pumpComponent(tester, sized(const RuviaAreaMap()), theme: theme));
    });
  });
}
