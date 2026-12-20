import "package:flutter_test/flutter_test.dart";
import "package:ruvia_kit/presentation/components/map/ruvia_map_click_shield.dart";
import "package:ruvia_kit/presentation/components/map/ruvia_map_zoom_buttons.dart";
import "package:ruvia_kit/testing.dart";

import "../../../helpers/screen_test_harness.dart";

void main() {
  late List<String> pressed;

  setUp(() => pressed = []);

  Future<void> pump(WidgetTester tester) {
    return pumpComponent(tester, RuviaMapZoomButtons(onZoomIn: () => pressed.add("in"), onZoomOut: () => pressed.add("out")));
  }

  testWidgets("zooms in and out, each button named in German", (tester) async {
    await pump(tester);

    await tester.tap(find.byTooltip("Vergrößern"));
    await tester.tap(find.byTooltip("Verkleinern"));

    expect(pressed, ["in", "out"]);
  });

  testWidgets("keeps its clicks from the map below in a browser", (tester) async {
    RuviaMapZoomButtons.debugRunsOnWeb = true;
    addTearDown(() => RuviaMapZoomButtons.debugRunsOnWeb = false);

    await pump(tester);

    final shield = find.byType(RuviaMapClickShield);
    expect(find.descendant(of: shield, matching: find.byTooltip("Vergrößern")), findsOneWidget);
    expect(find.descendant(of: shield, matching: find.byTooltip("Verkleinern")), findsOneWidget);
    expect(tester.widget<RuviaMapClickShield>(shield).intercepting, isTrue);
  });

  testWidgets("puts no view of its own under the buttons in an app, where Flutter keeps the clicks from the map", (tester) async {
    await pump(tester);

    expect(tester.widget<RuviaMapClickShield>(find.byType(RuviaMapClickShield)).intercepting, isFalse);
  });

  group("accessibility", () {
    testWidgets("passes the accessibility checks in light and dark, and with text at 200 %", (tester) async {
      await expectAccessibleInEveryMode(
        tester,
        (theme) => pumpComponent(
          tester,
          RuviaMapZoomButtons(onZoomIn: () {}, onZoomOut: () {}),
          theme: theme,
        ),
      );
    });
  });
}
