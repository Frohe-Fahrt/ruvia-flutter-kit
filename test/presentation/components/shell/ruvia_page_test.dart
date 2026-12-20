import "package:flutter/material.dart";
import "package:flutter/services.dart";
import "package:flutter_test/flutter_test.dart";
import "package:ruvia_kit/ruvia_kit.dart";
import "package:ruvia_kit/testing.dart";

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

  testWidgets("shrinks a title whose word is wider than the line, so the word stays whole", (tester) async {
    await pumpPage(tester, const RuviaPage(title: "Beförderungsbedingungen", children: []));

    final title = find.byKey(const Key("pageTitle"));
    final fontSize = tester.widget<Text>(title).style!.fontSize!;
    expect(fontSize, lessThan(28));
    expect(tester.getSize(title).width, lessThanOrEqualTo(390 - 2 * 16));
    expect(tester.getSize(title).height, moreOrLessEquals(fontSize * 36 / 28, epsilon: 0.5));
  });

  testWidgets("shrinks for the widest word, wherever it stands", (tester) async {
    await pumpPage(tester, const RuviaPage(title: "Beförderungsbedingungen neu", children: []));

    expect(tester.widget<Text>(find.byKey(const Key("pageTitle"))).style!.fontSize, lessThan(28));
  });

  testWidgets("keeps the theme's size for a title of short words, which wraps between them", (tester) async {
    await pumpPage(tester, const RuviaPage(title: "Fahrt am Montag ändern", children: []));

    final title = find.byKey(const Key("pageTitle"));
    expect(tester.widget<Text>(title).style!.fontSize, 28);
    expect(tester.getSize(title).height, greaterThan(36));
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

    testWidgets("takes the keyboard's focus through all of the content, also what lies below the action, before the action", (tester) async {
      final focused = <String>[];
      Widget button(String name) => TextButton(onPressed: () {}, onFocusChange: (hasFocus) => hasFocus ? focused.add(name) : null, child: Text(name));
      await pumpPage(
        tester,
        RuviaPage(
          title: "Tour",
          action: ElevatedButton(onPressed: () {}, onFocusChange: (hasFocus) => hasFocus ? focused.add("action") : null, child: const Text("action")),
          children: [
            for (final index in [1, 2, 3, 4]) SizedBox(height: 300, child: button("section $index")),
          ],
        ),
      );

      for (var press = 0; press < 5; press++) {
        await tester.sendKeyEvent(LogicalKeyboardKey.tab);
        await tester.pumpAndSettle();
      }

      expect(focused, ["section 1", "section 2", "section 3", "section 4", "action"]);
    });

    String? focusedKey() {
      String? found;
      FocusManager.instance.primaryFocus?.context?.visitAncestorElements((element) {
        final key = element.widget.key;
        if (key is ValueKey<String> && (key.value.startsWith("section-") || key.value == "pageAction")) {
          found = key.value;
          return false;
        }
        return true;
      });
      return found;
    }

    // Whether the section with the focus shows whole, with the ring the kit draws around it,
    // in the part of the page that scrolls, above the pinned action.
    bool inSight(WidgetTester tester) {
      final box = FocusManager.instance.primaryFocus!.context!.findRenderObject()! as RenderBox;
      final rect = (box.localToGlobal(Offset.zero) & box.size).inflate(RuviaFocusRing.outset);
      final view = tester.getRect(find.byType(SingleChildScrollView));
      return rect.top >= view.top - 0.5 && rect.bottom <= view.bottom + 0.5;
    }

    // The stops Tab, or Shift+Tab when [back], reaches from [from] until it leaves the sections.
    Future<List<String>> walk(WidgetTester tester, String from, {bool back = false}) async {
      Focus.of(tester.element(find.descendant(of: find.byKey(Key(from)), matching: find.byType(Text)))).requestFocus();
      await tester.pumpAndSettle();
      final reached = <String>[];
      for (var press = 0; press < 40; press++) {
        if (back) await tester.sendKeyDownEvent(LogicalKeyboardKey.shift);
        await tester.sendKeyEvent(LogicalKeyboardKey.tab);
        if (back) await tester.sendKeyUpEvent(LogicalKeyboardKey.shift);
        await tester.pumpAndSettle();
        final key = focusedKey();
        reached.add(key ?? "?");
        if (key != "pageAction") expect(inSight(tester), isTrue, reason: "$key in sight");
        if (key == null || !key.startsWith("section-")) break;
      }
      return reached;
    }

    Widget section(int index, {double height = 120}) => SizedBox(
      height: height,
      child: TextButton(key: Key("section-$index"), onPressed: () {}, child: Text("Abschnitt $index")),
    );

    Future<void> pumpTallPage(WidgetTester tester) => pumpPage(
      tester,
      RuviaPage(
        title: "Tour",
        action: ElevatedButton(key: const Key("pageAction"), onPressed: () {}, child: const Text("Schicht beenden")),
        children: [for (var index = 0; index < 20; index++) section(index)],
      ),
    );

    testWidgets("shows every section Tab reaches whole, with its ring, also those scrolled below the action", (tester) async {
      await pumpTallPage(tester);

      final reached = await walk(tester, "section-0");

      expect(reached, [for (var index = 1; index < 20; index++) "section-$index", "pageAction"]);
    });

    testWidgets("shows every section Shift+Tab reaches from the action whole, the last first", (tester) async {
      await pumpTallPage(tester);

      final reached = await walk(tester, "pageAction", back: true);

      expect(reached.take(20), [for (var index = 19; index >= 0; index--) "section-$index"]);
    });

    testWidgets("shows the first section again when Tab goes round from the action to it", (tester) async {
      await pumpTallPage(tester);
      await walk(tester, "section-0");
      expect(focusedKey(), "pageAction");

      await tester.sendKeyEvent(LogicalKeyboardKey.tab);
      await tester.pumpAndSettle();

      expect(focusedKey(), "section-0");
      expect(inSight(tester), isTrue);
    });

    testWidgets("shows the section Tab reaches when Tab passed a field in the same frame, though the field scrolls to its caret after it", (tester) async {
      await pumpPage(
        tester,
        RuviaPage(
          title: "Tour",
          children: [
            section(0),
            const TextField(key: Key("sectionNote")),
            // Far below the field, so a page scrolled to the field leaves the next section out of sight.
            const SizedBox(height: 1200),
            section(1),
          ],
        ),
      );
      Focus.of(tester.element(find.text("Abschnitt 0"))).requestFocus();
      await tester.pumpAndSettle();

      await tester.sendKeyEvent(LogicalKeyboardKey.tab);
      await tester.sendKeyEvent(LogicalKeyboardKey.tab);
      await tester.pumpAndSettle();

      expect(focusedKey(), "section-1");
      expect(inSight(tester), isTrue);
    });

    testWidgets("keeps the section Tab reaches in sight when a field Tab passed in the same frame scrolls a little to its caret after it", (tester) async {
      Future<void> pumpWithGap(double gap) => pumpPage(
        tester,
        RuviaPage(
          title: "Tour",
          children: [
            section(0, height: 300),
            const TextField(key: Key("sectionNote")),
            SizedBox(height: gap),
            section(1, height: 60),
            const SizedBox(height: 2000),
          ],
        ),
      );
      await pumpWithGap(0);
      final view = tester.getRect(find.byType(SingleChildScrollView));
      final field = tester.getRect(find.byKey(const Key("sectionNote")));
      final spacing = field.top - tester.getRect(find.byKey(const Key("section-0"))).bottom;
      // The field starts 20 px above the page's top, where it scrolls to its caret, and the next
      // section ends 8 px above the page's bottom, in sight with its ring until the page moves.
      await pumpWithGap(view.height - 8 + 20 - field.height - 2 * spacing - 60);
      Focus.of(tester.element(find.text("Abschnitt 0"))).requestFocus();
      await tester.pumpAndSettle();
      final position = tester.state<ScrollableState>(find.byType(Scrollable).first).position;
      position.jumpTo(position.pixels + tester.getRect(find.byKey(const Key("sectionNote"))).top - view.top + 20);
      await tester.pump();
      expect(tester.getRect(find.byKey(const Key("section-1"))).bottom, moreOrLessEquals(view.bottom - 8));

      await tester.sendKeyEvent(LogicalKeyboardKey.tab);
      await tester.sendKeyEvent(LogicalKeyboardKey.tab);
      await tester.pumpAndSettle();

      expect(focusedKey(), "section-1");
      expect(inSight(tester), isTrue);
    });

    testWidgets("leaves alone a stop that a page covered from the start holds, never laid out", (tester) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(
        MaterialApp(
          theme: themeData,
          home: Navigator(
            onGenerateInitialRoutes: (_, _) => [
              MaterialPageRoute<void>(
                builder: (_) => RuviaPage(
                  title: "Tour",
                  children: [TextButton(autofocus: true, onPressed: () {}, child: const Text("Abschnitt"))],
                ),
              ),
              MaterialPageRoute<void>(builder: (_) => const Scaffold(body: Text("Nachrichten"))),
            ],
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(tester.takeException(), isNull);
      expect(find.text("Nachrichten"), findsOneWidget);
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

  group("accessibility", () {
    testWidgets("passes the accessibility checks in light and dark, and with text at 200 %", (tester) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);

      await expectAccessibleInEveryMode(
        tester,
        (theme) => pumpLocalizedScreen(
          tester,
          RuviaPage(
            title: "Tour",
            intro: "06:00 – 10:00 Uhr",
            leading: const Text("Schichten"),
            action: action(),
            children: const [Text("Parchim, Lindenstraße 3")],
          ),
          theme: theme,
        ),
      );
    });
  });
}
