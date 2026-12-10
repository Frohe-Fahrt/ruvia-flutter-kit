import "package:flutter/material.dart";
import "package:flutter_test/flutter_test.dart";
import "package:ruvia_kit/ruvia_kit.dart";

import "../../../helpers/screen_test_harness.dart";

void main() {
  Future<void> pumpLayout(WidgetTester tester, {String? notice}) {
    return pumpLocalizedScreen(
      tester,
      AuthStepLayout(
        title: "Sign in",
        intro: "Enter your email address.",
        notice: notice,
        field: const TextField(key: Key("field")),
        actions: [RuviaButton.primary(key: const Key("action"), label: "Send code", onPressed: () {})],
      ),
    );
  }

  void setWindow(WidgetTester tester, Size size) {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
  }

  testWidgets("shows the logo, the title, the intro, the field and the buttons", (tester) async {
    await pumpLayout(tester);

    expect(find.byType(RuviaLogo), findsOneWidget);
    expect(find.text("Sign in"), findsOneWidget);
    expect(find.text("Enter your email address."), findsOneWidget);
    expect(find.byKey(const Key("field")), findsOneWidget);
    expect(find.byKey(const Key("action")), findsOneWidget);
  });

  testWidgets("shows a notice above the field", (tester) async {
    await pumpLayout(tester, notice: "Your session has ended.");

    expect(tester.getRect(find.text("Your session has ended.")).bottom, lessThan(tester.getRect(find.byKey(const Key("field"))).top));
  });

  testWidgets("pins the buttons to the bottom on a phone", (tester) async {
    setWindow(tester, const Size(402, 874));

    await pumpLayout(tester);

    // 874 high, less the 8 + 8 gaps below the last button.
    expect(tester.getBottomLeft(find.byKey(const Key("action"))).dy, 874 - 16);
  });

  testWidgets("puts the buttons right under the field in a browser window", (tester) async {
    setWindow(tester, const Size(1280, 800));

    await pumpLayout(tester);

    expect(tester.getTopLeft(find.byKey(const Key("action"))).dy, tester.getRect(find.byKey(const Key("field"))).bottom + 24);
  });

  testWidgets("is at most 480 wide on a tablet, buttons full width", (tester) async {
    setWindow(tester, const Size(1024, 768));

    await pumpLayout(tester);

    expect(tester.getSize(find.byKey(const Key("action"))).width, 480 - 2 * 16);
  });
}
