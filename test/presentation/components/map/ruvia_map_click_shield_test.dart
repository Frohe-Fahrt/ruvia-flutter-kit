import "package:flutter/material.dart";
import "package:flutter/services.dart";
import "package:flutter_test/flutter_test.dart";
import "package:pointer_interceptor/pointer_interceptor.dart";
import "package:ruvia_kit/presentation/components/map/ruvia_map_click_shield.dart";

import "../../../helpers/screen_test_harness.dart";

void main() {
  late List<String> pressed;

  setUp(() => pressed = []);

  Finder excludedFromFocus(Finder of) => find.ancestor(of: of, matching: find.byWidgetPredicate((widget) => widget is ExcludeFocus && widget.excluding));

  Future<void> pump(WidgetTester tester, {bool intercepting = true}) {
    return pumpComponent(
      tester,
      RuviaMapClickShield(
        intercepting: intercepting,
        child: SizedBox(
          width: 120,
          height: 48,
          child: TextButton(key: const Key("control"), onPressed: () => pressed.add("control"), child: const Text("Knopf")),
        ),
      ),
    );
  }

  testWidgets("keeps a browser's clicks from the map with an element as large as the control, behind it", (tester) async {
    await pump(tester);

    final interceptor = find.byType(PointerInterceptor);
    expect(tester.widget<PointerInterceptor>(interceptor).intercepting, isTrue);
    expect(tester.getRect(interceptor), tester.getRect(find.byKey(const Key("control"))));

    await tester.tap(find.byKey(const Key("control")));
    expect(pressed, ["control"], reason: "the control in front takes the click");
  });

  testWidgets("gives that element no stop of Tab, and leaves the control's buttons theirs", (tester) async {
    await pump(tester);

    expect(excludedFromFocus(find.byType(PointerInterceptor)), findsOneWidget);
    expect(excludedFromFocus(find.byKey(const Key("control"))), findsNothing);

    await tester.sendKeyEvent(LogicalKeyboardKey.tab);
    await tester.pump();
    final focused = FocusManager.instance.primaryFocus?.context;
    expect(find.ancestor(of: find.byElementPredicate((element) => element == focused), matching: find.byKey(const Key("control"))), findsOneWidget);
  });

  testWidgets("puts no element in an app, where Flutter keeps the clicks from the map", (tester) async {
    await pump(tester, intercepting: false);

    expect(tester.widget<PointerInterceptor>(find.byType(PointerInterceptor)).intercepting, isFalse);
  });
}
