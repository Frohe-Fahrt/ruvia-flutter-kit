import "dart:async";

import "package:flutter/material.dart";
import "package:flutter_test/flutter_test.dart";
import "package:maplibre_gl/maplibre_gl.dart";
import "package:mocktail/mocktail.dart";
import "package:ruvia_kit/ruvia_kit.dart";
import "package:ruvia_kit/testing.dart";

import "../../../helpers/recording_map_platform.dart";
import "../../../helpers/screen_test_harness.dart";

class MockAddressSearch extends Mock implements RuviaAddressSearch {}

void main() {
  const station = RuviaPlace(label: "Bahnhofstraße 1, 19288 Ludwigslust", latitude: 53.32681, longitude: 11.49987);
  const castle = RuviaPlace(label: "Schlossfreiheit 1, 19288 Ludwigslust", latitude: 53.3247, longitude: 11.4883);
  const ludwigslust = RuviaMapArea(
    geometry: {
      "type": "MultiPolygon",
      "coordinates": [
        [
          [
            [11.45, 53.30],
            [11.55, 53.30],
            [11.55, 53.35],
            [11.45, 53.30],
          ],
        ],
      ],
    },
  );

  late MockAddressSearch search;
  late List<RecordingMapPlatform> platforms;

  /// What each picker opened in the test closed with.
  late List<RuviaPlace?> results;

  setUp(() {
    search = MockAddressSearch();
    platforms = RecordingMapPlatform.install(addTearDown);
    results = [];
  });

  // Opens the picker from a button, as a field does.
  Future<void> openPicker(WidgetTester tester, {RuviaPlace? start, List<RuviaMapArea> areas = const [], Size size = const Size(393, 852)}) async {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await pumpLocalizedScreen(
      tester,
      Builder(
        builder: (context) => Scaffold(
          body: TextButton(
            onPressed: () async =>
                results.add(await RuviaPlacePicker.show(context, search: search, title: "Abholort auf der Karte", start: start, areas: areas)),
            child: const Text("open"),
          ),
        ),
      ),
    );
    await tester.tap(find.text("open"));
    await tester.pumpAndSettle();
    platforms.single.loadStyle();
    await tester.pumpAndSettle();
  }

  Future<void> rest(WidgetTester tester, double latitude, double longitude, {double zoom = 16}) async {
    platforms.single.restCamera(CameraPosition(target: LatLng(latitude, longitude), zoom: zoom));
    await tester.pumpAndSettle();
  }

  RuviaButton takeButton(WidgetTester tester) => tester.widget<RuviaButton>(find.byKey(const Key("placePickerTake")));

  group("RuviaPlacePicker", () {
    testWidgets("shows its title, what to do and a pin, over Germany without a start", (tester) async {
      await openPicker(tester);

      expect(find.text("Abholort auf der Karte"), findsOneWidget);
      expect(find.text("Verschieben Sie die Karte, bis die Nadel auf den Ort zeigt."), findsOneWidget);
      expect(find.byKey(const Key("placePickerPin")), findsOneWidget);
      expect(find.byTooltip("Schließen"), findsOneWidget);
      expect(find.text("Diesen Ort nehmen"), findsOneWidget);
      expect(takeButton(tester).onPressed, isNull);
      final map = tester.widget<RuviaAreaMap>(find.byType(RuviaAreaMap));
      expect(map.center, isNull);
      expect(map.areas, isEmpty);
      expect(map.fillsScreen, isTrue);
      expect(platforms.single.cameraMoves, isEmpty);
    });

    testWidgets("without a start, draws its areas, frames them and says that trips start and end in them", (tester) async {
      await openPicker(tester, areas: const [ludwigslust]);

      final map = tester.widget<RuviaAreaMap>(find.byType(RuviaAreaMap));
      expect(map.areas, const [ludwigslust]);
      expect(map.framesShapes, isTrue);
      expect(platforms.single.sources["ruvia-areas"]!["features"], hasLength(1));
      expect(platforms.single.cameraMoves.single.sublist(0, 2), [
        "newLatLngBounds",
        [
          [closeTo(53.30, 1e-9), closeTo(11.45, 1e-9)],
          [closeTo(53.35, 1e-9), closeTo(11.55, 1e-9)],
        ],
      ]);
      expect(find.text("Verschieben Sie die Karte, bis die Nadel auf den Ort zeigt. Fahrten beginnen und enden in den markierten Gebieten."), findsOneWidget);
    });

    testWidgets("with a start, stays there and draws its areas around it", (tester) async {
      await openPicker(tester, start: castle, areas: const [ludwigslust]);

      final map = tester.widget<RuviaAreaMap>(find.byType(RuviaAreaMap));
      expect(map.center, const RuviaMapPoint(latitude: 53.3247, longitude: 11.4883));
      expect(map.framesShapes, isFalse);
      expect(platforms.single.sources["ruvia-areas"]!["features"], hasLength(1));
      expect(platforms.single.cameraMoves, isEmpty);
    });

    testWidgets("asks to zoom in while the map shows too much for one address, and looks up nothing", (tester) async {
      await openPicker(tester);

      await rest(tester, 51.16, 10.45, zoom: 5);

      expect(find.text("Zoomen Sie näher heran, um einen Ort zu wählen."), findsOneWidget);
      expect(takeButton(tester).onPressed, isNull);
      verifyNever(() => search.addressAt(any(), any()));
    });

    testWidgets("looks up the address under the pin once the map rests close enough, and takes it", (tester) async {
      when(() => search.addressAt(53.3268, 11.4999)).thenAnswer((_) async => station);
      await openPicker(tester);

      await rest(tester, 53.3268, 11.4999, zoom: 14);
      expect(find.byKey(const Key("placePickerAddress")), findsOneWidget);
      expect(find.text("Bahnhofstraße 1, 19288 Ludwigslust"), findsOneWidget);

      await tester.tap(find.byKey(const Key("placePickerTake")));
      await tester.pumpAndSettle();

      expect(find.byType(RuviaPlacePicker), findsNothing);
      expect(results, [station]);
    });

    testWidgets("says it is looking while the address is on its way", (tester) async {
      final answer = Completer<RuviaPlace>();
      when(() => search.addressAt(53.3268, 11.4999)).thenAnswer((_) => answer.future);
      await openPicker(tester);

      platforms.single.restCamera(const CameraPosition(target: LatLng(53.3268, 11.4999), zoom: 16));
      // One frame for the cubit's state to arrive, one to draw it.
      await tester.pump();
      await tester.pump();

      expect(find.text("Adresse wird gesucht …"), findsOneWidget);
      expect(takeButton(tester).onPressed, isNull);
      answer.complete(station);
      await tester.pumpAndSettle();
    });

    testWidgets("says there is no address near, and takes nothing", (tester) async {
      when(() => search.addressAt(54.5, 11.0)).thenThrow(const OutsideAreaError("far"));
      await openPicker(tester);

      await rest(tester, 54.5, 11.0);

      expect(find.text("Hier ist keine Adresse in der Nähe."), findsOneWidget);
      expect(takeButton(tester).onPressed, isNull);
    });

    testWidgets("looks up nothing more when the map rests again on the same point, as after a change of its size", (tester) async {
      when(() => search.addressAt(53.3268, 11.4999)).thenAnswer((_) async => station);
      await openPicker(tester);

      await rest(tester, 53.3268, 11.4999);
      await rest(tester, 53.3268, 11.4999);

      expect(find.text("Bahnhofstraße 1, 19288 Ludwigslust"), findsOneWidget);
      verify(() => search.addressAt(53.3268, 11.4999)).called(1);
    });

    testWidgets("keeps the map the same size while it looks, finds a long address or finds none, so the map stays still", (tester) async {
      const long = RuviaPlace(
        label: "Boizenburg,Schwartower Straße, Schwartower Straße, Siedlung, 19258 Boizenburg/Elbe",
        latitude: 53.37780,
        longitude: 10.71971,
      );
      final answer = Completer<RuviaPlace>();
      when(() => search.addressAt(53.3790, 10.7270)).thenAnswer((_) => answer.future);
      when(() => search.addressAt(54.5, 11.0)).thenThrow(const OutsideAreaError("far"));
      await openPicker(tester, size: const Size(320, 640));

      platforms.single.restCamera(const CameraPosition(target: LatLng(53.3790, 10.7270), zoom: 16));
      await tester.pump();
      await tester.pump();
      final looking = tester.getSize(find.byType(RuviaAreaMap));
      answer.complete(long);
      await tester.pumpAndSettle();
      final found = tester.getSize(find.byType(RuviaAreaMap));
      await rest(tester, 54.5, 11.0);
      final none = tester.getSize(find.byType(RuviaAreaMap));

      expect(find.text("Adresse wird gesucht …"), findsNothing);
      expect(found, looking);
      expect(none, looking);
    });

    testWidgets("starts at its start, which keeps its own address when the map first rests there", (tester) async {
      await openPicker(tester, start: castle);

      final map = tester.widget<RuviaAreaMap>(find.byType(RuviaAreaMap));
      expect(map.center, const RuviaMapPoint(latitude: 53.3247, longitude: 11.4883));
      await rest(tester, 53.3247, 11.4883);

      expect(find.text("Schlossfreiheit 1, 19288 Ludwigslust"), findsOneWidget);
      expect(takeButton(tester).onPressed, isNotNull);
      verifyNever(() => search.addressAt(any(), any()));
    });

    testWidgets("looks up a new address once the map moves away from the start", (tester) async {
      when(() => search.addressAt(53.3268, 11.4999)).thenAnswer((_) async => station);
      await openPicker(tester, start: castle);

      await rest(tester, 53.3268, 11.4999);

      expect(find.text("Bahnhofstraße 1, 19288 Ludwigslust"), findsOneWidget);
      expect(find.text("Schlossfreiheit 1, 19288 Ludwigslust"), findsNothing);
    });

    testWidgets("closes with nothing on the close button", (tester) async {
      await openPicker(tester, start: castle);

      await tester.tap(find.byTooltip("Schließen"));
      await tester.pumpAndSettle();

      expect(find.byType(RuviaPlacePicker), findsNothing);
      expect(results, [null]);
    });

    testWidgets("keeps its address and button in a column of at most 480 in a wide window", (tester) async {
      await openPicker(tester, start: castle, size: const Size(1440, 900));

      expect(tester.getSize(find.byKey(const Key("placePickerTake"))).width, 480 - 2 * RuviaSpacing.space4);
    });
  });

  group("accessibility", () {
    testWidgets("passes the accessibility checks in light and dark, and with text at 200 %", (tester) async {
      tester.view.physicalSize = const Size(393, 852);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);

      await expectAccessibleInEveryMode(tester, (theme) async {
        // A picker takes its colours as it opens, so each theme opens one.
        final close = find.byTooltip("Schließen");
        if (close.evaluate().isNotEmpty) {
          await tester.tap(close);
          await tester.pumpAndSettle();
        }
        await pumpLocalizedScreen(
          tester,
          Builder(
            builder: (context) => Scaffold(
              body: TextButton(
                onPressed: () async => results.add(await RuviaPlacePicker.show(context, search: search, title: "Abholort auf der Karte")),
                child: const Text("open"),
              ),
            ),
          ),
          theme: theme,
        );
        await tester.pumpAndSettle();
        await tester.tap(find.text("open"));
        await tester.pumpAndSettle();
        platforms.last.loadStyle();
        await tester.pumpAndSettle();
      });
    });
  });
}
