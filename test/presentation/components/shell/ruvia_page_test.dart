import "package:flutter/material.dart";
import "package:flutter_test/flutter_test.dart";
import "package:ruvia_kit/ruvia_kit.dart";

import "../../../helpers/screen_test_harness.dart";

void main() {
  Future<void> pumpPage(WidgetTester tester, Widget page, {Size size = const Size(390, 844)}) async {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await pumpLocalizedScreen(tester, page);
  }

  ElevatedButton action() => ElevatedButton(onPressed: () {}, child: const Text("Schicht beginnen"));

  testWidgets("puts what leads above the title, and the intro below it", (tester) async {
    await pumpPage(tester, const RuviaPage(title: "Tour", intro: "06:00 – 10:00 Uhr", leading: Text("Schichten"), children: []));

    expect(tester.getRect(find.text("Schichten")).bottom, lessThanOrEqualTo(tester.getRect(find.text("Tour")).top));
    expect(tester.getRect(find.text("Tour")).bottom, lessThanOrEqualTo(tester.getRect(find.text("06:00 – 10:00 Uhr")).top));
    expect(tester.widget<Text>(find.text("06:00 – 10:00 Uhr")).style?.color, RuviaColors.light.inkMuted);
  });

  testWidgets("shows only the title without them", (tester) async {
    await pumpPage(tester, const RuviaPage(title: "Tour", children: []));

    expect(find.byKey(const Key("pageTitle")), findsOneWidget);
    expect(find.byType(Text), findsOneWidget);
  });

  testWidgets("reads the title as a heading", (tester) async {
    final semantics = tester.ensureSemantics();
    await pumpPage(tester, const RuviaPage(title: "Tour", children: []));

    expect(tester.getSemantics(find.byKey(const Key("pageTitle"))), isSemantics(isHeader: true, label: "Tour"));
    semantics.dispose();
  });

  group("on a phone", () {
    testWidgets("pins the action across the bottom, and scrolls what trails with the sections", (tester) async {
      await pumpPage(tester, RuviaPage(title: "Tour", action: action(), trailing: const [Text("trailing")], children: const [Text("section")]));

      expect(
        tester.getRect(find.byType(ElevatedButton)),
        const Rect.fromLTRB(RuviaSpacing.space4, 844 - RuviaSpacing.space4 - 48, 390 - RuviaSpacing.space4, 844 - RuviaSpacing.space4),
      );
      expect(tester.getRect(find.text("section")).bottom, lessThanOrEqualTo(tester.getRect(find.text("trailing")).top));
      expect(tester.getRect(find.text("trailing")).bottom, lessThan(tester.getRect(find.byType(ElevatedButton)).top));
      expect(find.ancestor(of: find.text("trailing"), matching: find.byType(SingleChildScrollView)), findsOneWidget);
      expect(find.ancestor(of: find.byType(ElevatedButton), matching: find.byType(SingleChildScrollView)), findsNothing);
    });

    testWidgets("is a phone up to 599 px", (tester) async {
      await pumpPage(
        tester,
        RuviaPage(title: "Tour", action: action(), children: const []),
        size: const Size(599, 844),
      );

      expect(find.ancestor(of: find.byType(ElevatedButton), matching: find.byType(SingleChildScrollView)), findsNothing);
    });

    testWidgets("keeps the sections 16 px from the sides", (tester) async {
      await pumpPage(
        tester,
        const RuviaPage(
          title: "Tour",
          children: [SizedBox(key: Key("section"), height: 10)],
        ),
      );

      final section = tester.getRect(find.byKey(const Key("section")));
      expect(section.left, RuviaSpacing.space4);
      expect(section.right, 390 - RuviaSpacing.space4);
    });
  });

  group("in a wide window", () {
    testWidgets("puts the action after the sections and what trails after the action, in a column of 480 px", (tester) async {
      await pumpPage(
        tester,
        RuviaPage(title: "Tour", action: action(), trailing: const [Text("trailing")], children: const [Text("section")]),
        size: const Size(1024, 768),
      );

      final button = tester.getRect(find.byType(ElevatedButton));
      expect(button.width, RuviaSize.contentMaxWidth);
      expect(button.left, (1024 - RuviaSize.contentMaxWidth) / 2);
      expect(tester.getRect(find.text("section")).bottom, lessThanOrEqualTo(button.top));
      expect(button.bottom, lessThanOrEqualTo(tester.getRect(find.text("trailing")).top));
      expect(find.ancestor(of: find.byType(ElevatedButton), matching: find.byType(SingleChildScrollView)), findsOneWidget);
    });

    testWidgets("starts at 600 px", (tester) async {
      await pumpPage(
        tester,
        RuviaPage(title: "Tour", action: action(), children: const []),
        size: const Size(600, 800),
      );

      expect(find.ancestor(of: find.byType(ElevatedButton), matching: find.byType(SingleChildScrollView)), findsOneWidget);
    });
  });
}
