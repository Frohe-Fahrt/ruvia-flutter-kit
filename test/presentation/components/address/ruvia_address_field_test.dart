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
  const square = RuviaPlace(label: "Bahnhofsplatz, 19300 Grabow", latitude: 53.2801, longitude: 11.5662);
  const castle = RuviaPlace(label: "Schlossfreiheit 1, 19288 Ludwigslust", latitude: 53.3247, longitude: 11.4883);

  late MockAddressSearch search;
  late List<RecordingMapPlatform> platforms;

  /// Every place the field reported, null for a choice taken back.
  late List<RuviaPlace?> changes;

  setUp(() {
    search = MockAddressSearch();
    platforms = RecordingMapPlatform.install(addTearDown);
    changes = [];
  });

  Widget field({
    RuviaPlace? place,
    RuviaPlace? mapStart,
    List<RuviaMapArea> mapAreas = const [],
    String? errorText,
    String? helperText,
    bool enabled = true,
    String? mapTitle = "Abholort auf der Karte",
  }) {
    return Padding(
      padding: const EdgeInsets.all(16),
      child: RuviaAddressField(
        label: "Abholort",
        search: search,
        mapTitle: mapTitle,
        place: place,
        mapStart: mapStart,
        mapAreas: mapAreas,
        errorText: errorText,
        helperText: helperText,
        enabled: enabled,
        onChanged: changes.add,
      ),
    );
  }

  Future<void> pumpField(WidgetTester tester, Widget child) => pumpLocalizedScreen(tester, Scaffold(body: child));

  Future<void> type(WidgetTester tester, String text) async {
    await tester.enterText(find.byType(TextField), text);
    await tester.pump(AddressSearchCubit.typingPause);
    await tester.pumpAndSettle();
  }

  String fieldText(WidgetTester tester) => tester.widget<TextField>(find.byType(TextField)).controller!.text;

  group("RuviaAddressField", () {
    testWidgets("shows its label above an empty field, and a button for the map", (tester) async {
      await pumpField(tester, field());

      expect(find.text("Abholort"), findsOneWidget);
      expect(fieldText(tester), "");
      expect(find.byTooltip("Auf der Karte wählen"), findsOneWidget);
    });

    testWidgets("shows the place it is given", (tester) async {
      await pumpField(tester, field(place: castle));

      expect(fieldText(tester), "Schlossfreiheit 1, 19288 Ludwigslust");
    });

    testWidgets("suggests the places the search finds for what is typed", (tester) async {
      when(() => search.addressSuggestions("Bahnhof")).thenAnswer((_) async => [station, square]);
      await pumpField(tester, field());

      await type(tester, "Bahnhof");

      expect(find.byKey(const Key("addressSuggestions")), findsOneWidget);
      expect(find.text("Bahnhofstraße 1, 19288 Ludwigslust"), findsOneWidget);
      expect(find.text("Bahnhofsplatz, 19300 Grabow"), findsOneWidget);
    });

    testWidgets("says it is searching until the search answers", (tester) async {
      when(() => search.addressSuggestions("Bahnhof")).thenAnswer((_) async => [station]);
      await pumpField(tester, field());

      await tester.enterText(find.byType(TextField), "Bahnhof");
      await tester.pump();

      expect(find.text("Sucht …"), findsOneWidget);
      await tester.pump(AddressSearchCubit.typingPause);
      await tester.pumpAndSettle();
      expect(find.text("Sucht …"), findsNothing);
    });

    testWidgets("shows a spinner at the field's end while it searches, before the map button", (tester) async {
      final answer = Completer<List<RuviaPlace>>();
      when(() => search.addressSuggestions("Bahnhof")).thenAnswer((_) => answer.future);
      await pumpField(tester, field());
      final spinner = find.descendant(of: find.byType(TextField), matching: find.byType(RuviaFieldSpinner));
      expect(spinner, findsNothing);

      await tester.enterText(find.byType(TextField), "Bahnhof");
      await tester.pump();

      expect(spinner, findsOneWidget);
      expect(tester.getCenter(spinner).dx, lessThan(tester.getCenter(find.byTooltip("Auf der Karte wählen")).dx));
      answer.complete([station]);
      await tester.pump(AddressSearchCubit.typingPause);
      await tester.pumpAndSettle();
      expect(spinner, findsNothing);
      expect(find.byTooltip("Auf der Karte wählen"), findsOneWidget);
    });

    testWidgets("shows the spinner over the places found before while it searches again, then the new places", (tester) async {
      final answer = Completer<List<RuviaPlace>>();
      when(() => search.addressSuggestions("Bahnhof")).thenAnswer((_) async => [station, square]);
      when(() => search.addressSuggestions("Bahnhofsplatz")).thenAnswer((_) => answer.future);
      await pumpField(tester, field());
      await type(tester, "Bahnhof");
      final spinner = find.descendant(of: find.byType(TextField), matching: find.byType(RuviaFieldSpinner));
      expect(spinner, findsNothing);

      await tester.enterText(find.byType(TextField), "Bahnhofsplatz");
      await tester.pump(AddressSearchCubit.typingPause);
      await tester.pump();

      expect(find.text("Bahnhofstraße 1, 19288 Ludwigslust"), findsOneWidget);
      expect(spinner, findsOneWidget);
      answer.complete([square]);
      await tester.pumpAndSettle();
      expect(spinner, findsNothing);
      expect(find.text("Bahnhofstraße 1, 19288 Ludwigslust"), findsNothing);
    });

    testWidgets("shows the spinner alone at the end of a field without a map", (tester) async {
      final answer = Completer<List<RuviaPlace>>();
      when(() => search.addressSuggestions("Bahnhof")).thenAnswer((_) => answer.future);
      await pumpField(tester, field(mapTitle: null));

      await tester.enterText(find.byType(TextField), "Bahnhof");
      await tester.pump();

      expect(find.descendant(of: find.byType(TextField), matching: find.byType(RuviaFieldSpinner)), findsOneWidget);
      expect(find.byTooltip("Auf der Karte wählen"), findsNothing);
      answer.complete([]);
      await tester.pump(AddressSearchCubit.typingPause);
      await tester.pumpAndSettle();
      expect(find.byType(RuviaFieldSpinner), findsNothing);
    });

    testWidgets("takes a suggestion that is tapped, and reports it", (tester) async {
      when(() => search.addressSuggestions("Bahnhof")).thenAnswer((_) async => [station, square]);
      await pumpField(tester, field());
      await type(tester, "Bahnhof");

      await tester.tap(find.text("Bahnhofsplatz, 19300 Grabow"));
      await tester.pumpAndSettle();

      expect(fieldText(tester), "Bahnhofsplatz, 19300 Grabow");
      expect(find.byKey(const Key("addressSuggestions")), findsNothing);
      expect(changes, [square]);
    });

    testWidgets("takes the first suggestion on Enter", (tester) async {
      when(() => search.addressSuggestions("Bahnhof")).thenAnswer((_) async => [station, square]);
      await pumpField(tester, field());
      await type(tester, "Bahnhof");

      await tester.testTextInput.receiveAction(TextInputAction.done);
      await tester.pumpAndSettle();

      expect(fieldText(tester), "Bahnhofstraße 1, 19288 Ludwigslust");
      expect(changes, [station]);
    });

    testWidgets("takes nothing on Enter without a suggestion", (tester) async {
      when(() => search.addressSuggestions("Bahnhof")).thenAnswer((_) async => []);
      await pumpField(tester, field());
      await type(tester, "Bahnhof");

      await tester.testTextInput.receiveAction(TextInputAction.done);
      await tester.pumpAndSettle();

      expect(changes, isEmpty);
    });

    testWidgets("takes the choice back once its text is changed", (tester) async {
      when(() => search.addressSuggestions(any())).thenAnswer((_) async => [station]);
      await pumpField(tester, field(place: castle));

      await type(tester, "Schlossfreiheit 1, 19288 Ludwigs");
      await type(tester, "Schlossfreiheit 1, 19288 Ludwig");

      expect(changes, [null]);
    });

    testWidgets("suggests again for text left without a choice once the field takes the focus back", (tester) async {
      when(() => search.addressSuggestions("Bahnhof")).thenAnswer((_) async => [station, square]);
      await pumpField(tester, field());

      await type(tester, "Bahnhof");
      tester.binding.focusManager.primaryFocus!.unfocus();
      await tester.pumpAndSettle();
      expect(find.byKey(const Key("addressSuggestions")), findsNothing);

      await tester.tap(find.byType(TextField));
      await tester.pump(AddressSearchCubit.typingPause);
      await tester.pumpAndSettle();

      expect(find.text("Bahnhofstraße 1, 19288 Ludwigslust"), findsOneWidget);
      expect(find.text("Bahnhofsplatz, 19300 Grabow"), findsOneWidget);
      expect(changes, isEmpty);
    });

    testWidgets("suggests nothing when a field with a place chosen takes the focus", (tester) async {
      await pumpField(tester, field(place: castle));

      await tester.tap(find.byType(TextField));
      await tester.pump(AddressSearchCubit.typingPause);
      await tester.pumpAndSettle();

      verifyNever(() => search.addressSuggestions(any()));
      expect(find.byKey(const Key("addressSuggestions")), findsNothing);
    });

    testWidgets("says when no address matches", (tester) async {
      when(() => search.addressSuggestions("Bahnhfo")).thenAnswer((_) async => []);
      await pumpField(tester, field());

      await type(tester, "Bahnhfo");

      expect(find.text("Keine passende Adresse gefunden. Prüfen Sie die Schreibweise, oder wählen Sie den Ort auf der Karte."), findsOneWidget);
    });

    testWidgets("says why the search failed", (tester) async {
      when(() => search.addressSuggestions("Bahnhof")).thenThrow(const NetworkError("offline"));
      await pumpField(tester, field());

      await type(tester, "Bahnhof");

      expect(find.text("Keine Verbindung. Bitte prüfen Sie Ihr Internet und versuchen Sie es noch einmal."), findsOneWidget);
    });

    testWidgets("shows its helper text, and an error in its place", (tester) async {
      await pumpField(tester, field(helperText: "Wo Sie abgeholt werden"));
      expect(find.text("Wo Sie abgeholt werden"), findsOneWidget);

      await pumpField(tester, field(helperText: "Wo Sie abgeholt werden", errorText: "Dieser Ort liegt außerhalb des Bediengebiets."));

      expect(find.text("Dieser Ort liegt außerhalb des Bediengebiets."), findsOneWidget);
      expect(find.text("Wo Sie abgeholt werden"), findsNothing);
    });

    testWidgets("shows a new place the app gives it, such as after swapping pick-up and drop-off", (tester) async {
      await pumpField(tester, field(place: castle));

      await pumpField(tester, field(place: station));

      expect(fieldText(tester), "Bahnhofstraße 1, 19288 Ludwigslust");
      expect(changes, isEmpty);
    });

    testWidgets("empties itself when the app takes its place away", (tester) async {
      await pumpField(tester, field(place: castle));

      await pumpField(tester, field());

      expect(fieldText(tester), "");
    });

    testWidgets("takes the place picked on the map, which starts at the field's place", (tester) async {
      when(() => search.addressAt(53.3268, 11.4999)).thenAnswer((_) async => station);
      await pumpField(tester, field(place: castle, mapStart: square));

      await tester.tap(find.byTooltip("Auf der Karte wählen"));
      await tester.pumpAndSettle();
      expect(find.text("Abholort auf der Karte"), findsOneWidget);
      expect(tester.widget<RuviaAreaMap>(find.byType(RuviaAreaMap)).center, const RuviaMapPoint(latitude: 53.3247, longitude: 11.4883));
      platforms.single.loadStyle();
      platforms.single.restCamera(const CameraPosition(target: LatLng(53.3268, 11.4999), zoom: 16));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key("placePickerTake")));
      await tester.pumpAndSettle();

      expect(find.byType(RuviaPlacePicker), findsNothing);
      expect(fieldText(tester), "Bahnhofstraße 1, 19288 Ludwigslust");
      expect(changes, [station]);
    });

    testWidgets("starts the map at its map start while it has no place", (tester) async {
      await pumpField(tester, field(mapStart: square));

      await tester.tap(find.byTooltip("Auf der Karte wählen"));
      await tester.pumpAndSettle();

      expect(tester.widget<RuviaAreaMap>(find.byType(RuviaAreaMap)).center, const RuviaMapPoint(latitude: 53.2801, longitude: 11.5662));
    });

    testWidgets("draws its map areas on the map", (tester) async {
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
      await pumpField(tester, field(mapAreas: const [ludwigslust]));

      await tester.tap(find.byTooltip("Auf der Karte wählen"));
      await tester.pumpAndSettle();

      expect(tester.widget<RuviaPlacePicker>(find.byType(RuviaPlacePicker)).areas, const [ludwigslust]);
      expect(tester.widget<RuviaAreaMap>(find.byType(RuviaAreaMap)).areas, const [ludwigslust]);
    });

    testWidgets("keeps its place when the map is closed without one", (tester) async {
      await pumpField(tester, field(place: castle));

      await tester.tap(find.byTooltip("Auf der Karte wählen"));
      await tester.pumpAndSettle();
      await tester.tap(find.byTooltip("Schließen"));
      await tester.pumpAndSettle();

      expect(fieldText(tester), "Schlossfreiheit 1, 19288 Ludwigslust");
      expect(changes, isEmpty);
    });

    testWidgets("has no map button without a map title", (tester) async {
      await pumpField(tester, field(mapTitle: null));

      expect(find.byIcon(Icons.map_outlined), findsNothing);
      expect(find.byTooltip("Auf der Karte wählen"), findsNothing);
    });

    testWidgets("takes no text and opens no map while switched off", (tester) async {
      await pumpField(tester, field(enabled: false));

      expect(tester.widget<TextField>(find.byType(TextField)).enabled, isFalse);
      expect(tester.widget<IconButton>(find.widgetWithIcon(IconButton, Icons.map_outlined)).onPressed, isNull);
    });
  });

  group("accessibility", () {
    testWidgets("passes the accessibility checks in light and dark, and with text at 200 %", (tester) async {
      await expectAccessibleInEveryMode(
        tester,
        (theme) => pumpLocalizedScreen(
          tester,
          Scaffold(
            body: SingleChildScrollView(
              child: Column(
                children: [
                  field(place: station, helperText: "Wo der Bus dich abholt"),
                  field(errorText: "Bitte einen Abholort wählen"),
                  field(enabled: false),
                ],
              ),
            ),
          ),
          theme: theme,
        ),
      );
    });
  });
}
