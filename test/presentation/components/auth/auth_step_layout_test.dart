import "package:flutter/material.dart";
import "package:flutter_test/flutter_test.dart";
import "package:ruvia_kit/ruvia_kit.dart";
import "package:ruvia_kit/testing.dart";

import "../../../helpers/screen_test_harness.dart";

void main() {
  Future<void> pumpLayout(WidgetTester tester, {String? notice, String? alert}) {
    return pumpLocalizedScreen(
      tester,
      AuthStepLayout(
        title: "Sign in",
        intro: "Enter your email address.",
        notice: notice,
        alert: alert,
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

  testWidgets("shows an alert right above the buttons on a phone", (tester) async {
    setWindow(tester, const Size(402, 874));

    await pumpLayout(tester, alert: "Too many codes.");

    expect(tester.getRect(find.byKey(const Key("authStepAlert"))).bottom, tester.getRect(find.byKey(const Key("action"))).top - 16);
    expect(tester.getBottomLeft(find.byKey(const Key("action"))).dy, 874 - 16);
  });

  testWidgets("shows an alert between the field and the buttons in a browser window", (tester) async {
    setWindow(tester, const Size(1280, 800));

    await pumpLayout(tester, alert: "Too many codes.");

    expect(tester.getRect(find.byKey(const Key("authStepAlert"))).top, tester.getRect(find.byKey(const Key("field"))).bottom + 24);
    expect(tester.getRect(find.byKey(const Key("action"))).top, tester.getRect(find.byKey(const Key("authStepAlert"))).bottom + 16);
  });

  testWidgets("reads the alert out to a screen reader when it shows", (tester) async {
    final semantics = tester.ensureSemantics();

    await pumpLayout(tester, alert: "Too many codes.");

    expect(tester.getSemantics(find.text("Too many codes.")), matchesSemantics(label: "Too many codes.", isLiveRegion: true));
    semantics.dispose();
  });

  testWidgets("shows no alert without one", (tester) async {
    await pumpLayout(tester);

    expect(find.byKey(const Key("authStepAlert")), findsNothing);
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

  group("accessibility", () {
    testWidgets("passes the accessibility checks in light and dark, and with text at 200 %", (tester) async {
      await expectAccessibleInEveryMode(
        tester,
        (theme) => pumpLocalizedScreen(
          tester,
          AuthStepLayout(
            title: "Anmelden",
            intro: "Gib deine E-Mail-Adresse ein.",
            notice: "Deine Sitzung ist abgelaufen.",
            alert: "Das hat nicht geklappt.",
            field: const TextField(decoration: InputDecoration(labelText: "E-Mail")),
            actions: [RuviaButton.primary(label: "Code senden", onPressed: () {})],
          ),
          theme: theme,
        ),
      );
    });
  });
}
