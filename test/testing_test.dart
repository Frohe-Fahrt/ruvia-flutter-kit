import "package:flutter/material.dart";
import "package:flutter/services.dart";
import "package:flutter_test/flutter_test.dart";
import "package:ruvia_kit/ruvia_kit.dart";
import "package:ruvia_kit/testing.dart";

import "helpers/screen_test_harness.dart";

void main() {
  Future<void> expectFails(WidgetTester tester, String guideline) async {
    await expectLater(() => expectAccessible(tester), throwsA(isA<TestFailure>().having((failure) => failure.message, "message", contains(guideline))));
  }

  group("expectAccessible", () {
    testWidgets("passes buttons, fields and text of the theme", (tester) async {
      await pumpComponent(
        tester,
        Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text("Parchim, Lindenstraße 3"),
            RuviaButton.primary(label: "Buchen", onPressed: () {}),
            IconButton(icon: const Icon(Icons.close), tooltip: "Schließen", onPressed: () {}),
          ],
        ),
      );

      await expectAccessible(tester);
    });

    testWidgets("fails a tap target without a label", (tester) async {
      await pumpComponent(tester, IconButton(icon: const Icon(Icons.close), onPressed: () {}));

      await expectFails(tester, "Tappable widgets should have a semantic label");
    });

    testWidgets("fails a tap target the keyboard cannot reach", (tester) async {
      await pumpComponent(tester, GestureDetector(onTap: () {}, child: const Text("Abbrechen")));

      await expectFails(tester, "Tappable widgets take the keyboard's focus");
    });

    testWidgets("fails a long-press target the keyboard cannot reach", (tester) async {
      await pumpComponent(tester, GestureDetector(onLongPress: () {}, child: const Text("Abbrechen")));

      await expectFails(tester, "Tappable widgets take the keyboard's focus");
    });

    testWidgets("passes a part of a row the screen reader hears as one, which the row's focus reaches", (tester) async {
      await pumpComponent(
        tester,
        MergeSemantics(
          child: InkWell(
            onTap: () {},
            child: Semantics(container: true, onTap: () {}, child: const Text("Rollator")),
          ),
        ),
      );

      await expectAccessible(tester);
    });

    testWidgets("fails a tap target that hides its focus from a screen reader", (tester) async {
      await pumpComponent(
        tester,
        Semantics(
          button: true,
          label: "Abbrechen",
          onTap: () {},
          excludeSemantics: true,
          child: InkWell(onTap: () {}, child: const Text("Abbrechen")),
        ),
      );

      await expectFails(tester, "Tappable widgets take the keyboard's focus");
    });

    testWidgets("passes a modal barrier, which Escape closes", (tester) async {
      await pumpComponent(
        tester,
        Builder(
          builder: (context) => TextButton(
            onPressed: () => showModalBottomSheet<void>(context: context, builder: (_) => const Text("Beginn")),
            child: const Text("Öffnen"),
          ),
        ),
      );
      await tester.tap(find.text("Öffnen"));
      await tester.pumpAndSettle();

      await expectAccessible(tester);
    });

    testWidgets("passes a sheet's drag handle, since Escape closes the sheet", (tester) async {
      await pumpComponent(
        tester,
        Builder(
          builder: (context) => TextButton(
            onPressed: () => showModalBottomSheet<void>(context: context, showDragHandle: true, builder: (_) => const Text("Störung melden")),
            child: const Text("Öffnen"),
          ),
        ),
      );
      await tester.tap(find.text("Öffnen"));
      await tester.pumpAndSettle();

      await expectAccessible(tester);
      await tester.sendKeyEvent(LogicalKeyboardKey.escape);
      await tester.pumpAndSettle();
      expect(find.text("Störung melden"), findsNothing);
    });

    testWidgets("fails a tap target named otherwise than the drag handle", (tester) async {
      await pumpComponent(tester, Semantics(label: "Schließen?", onTap: () {}, container: true, child: const SizedBox.square(dimension: 48)));

      await expectFails(tester, "Tappable widgets take the keyboard's focus");
    });

    testWidgets("fails text below a contrast of 4.5:1", (tester) async {
      await pumpComponent(tester, Text("Abfahrt 06:12", style: TextStyle(color: RuviaColors.light.lineStrong)));

      await expectFails(tester, "Text contrast should follow WCAG guidelines");
    });

    testWidgets("passes the logo, whose brand colour WCAG asks no contrast of", (tester) async {
      await pumpComponent(tester, const RuviaLogo());

      await expectAccessible(tester);
    });
  });

  group("expectAccessibleInEveryMode", () {
    for (final (mode, ink) in [("light", Palette.inkDark), ("dark", Palette.inkLight)]) {
      testWidgets("fails a screen whose text does not read in the $mode theme", (tester) async {
        // Text in one theme's fixed ink: it reads on that theme's background only.
        await expectLater(
          () => expectAccessibleInEveryMode(
            tester,
            (theme) => pumpComponent(
              tester,
              Text("Abfahrt 06:12", style: TextStyle(color: ink)),
              theme: theme,
            ),
          ),
          throwsA(isA<TestFailure>()),
        );
      });
    }

    testWidgets("builds the screen with text at 100 %, then at 100 % again, then at 200 %", (tester) async {
      final scales = <double>[];

      await expectAccessibleInEveryMode(tester, (theme) async {
        await pumpComponent(tester, const Text("Fahrt"), theme: theme);
        scales.add(MediaQuery.textScalerOf(tester.element(find.text("Fahrt"))).scale(10) / 10);
      });

      expect(scales, [1.0, 1.0, 2.0]);
    });

    testWidgets("fails a screen whose text overflows at 200 %", (tester) async {
      await expectAccessibleInEveryMode(
        tester,
        (theme) => pumpComponent(
          tester,
          const SizedBox(width: 200, height: 20, child: Row(children: [Text("Lindenstraße")])),
          theme: theme,
        ),
      );

      expect(tester.takeException(), isFlutterError);
    });
  });

  group("expectFocusVisible", () {
    Future<void> expectUnseen(WidgetTester tester, Matcher stops) async {
      await expectLater(
        () => expectFocusVisible(tester),
        throwsA(isA<TestFailure>().having((failure) => failure.message, "message", allOf(contains("the keyboard's focus shows nowhere"), stops))),
      );
    }

    testWidgets("passes the kit's ring, the theme's buttons and a field", (tester) async {
      await pumpComponent(
        tester,
        Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            RuviaButton.primary(label: "Buchen", onPressed: () {}),
            IconButton(icon: const Icon(Icons.close), tooltip: "Schließen", onPressed: () {}),
            OutlinedButton(onPressed: () {}, child: const Text("Später")),
            const SizedBox(width: 200, child: TextField()),
            RuviaFocusRing(
              borderRadius: BorderRadius.circular(RuviaRadius.sm),
              child: InkWell(onTap: () {}, child: const Text("Rollator")),
            ),
          ],
        ),
      );

      await expectFocusVisible(tester);
    });

    testWidgets("fails every stop that shows no focus, by its text", (tester) async {
      await pumpComponent(
        tester,
        Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            InkWell(onTap: () {}, child: const Text("Rollator")),
            RuviaButton.primary(label: "Buchen", onPressed: () {}),
            InkWell(onTap: () {}, child: const Text("Assistenzhund")),
          ],
        ),
      );

      await expectUnseen(
        tester,
        allOf(
          predicate<String>((message) => "Rollator".allMatches(message).length == 1, "names Rollator once"),
          predicate<String>((message) => "Assistenzhund".allMatches(message).length == 1, "names Assistenzhund once"),
          isNot(contains("Buchen")),
        ),
      );
    });

    testWidgets("fails a button whose edge stays the same when focused", (tester) async {
      await pumpComponent(
        tester,
        OutlinedButton(
          style: OutlinedButton.styleFrom(side: const BorderSide(color: Palette.inkDark, width: 2)),
          onPressed: () {},
          child: const Text("Später"),
        ),
      );

      await expectUnseen(tester, contains("Später"));
    });

    testWidgets("fails a button whose edge turns primary at only 1 px when focused", (tester) async {
      await pumpComponent(
        tester,
        Builder(
          builder: (context) => OutlinedButton(
            style: ButtonStyle(
              side: WidgetStateBorderSide.resolveWith(
                (states) => states.contains(WidgetState.focused) ? BorderSide(color: RuviaColors.of(context).primary) : BorderSide.none,
              ),
            ),
            onPressed: () {},
            child: const Text("Später"),
          ),
        ),
      );

      await expectUnseen(tester, contains("Später"));
    });

    testWidgets("passes a screen with nothing to focus", (tester) async {
      await pumpComponent(tester, const Text("Fahrt"));

      await expectFocusVisible(tester);
    });

    testWidgets("fails a field whose focused border is 1 px", (tester) async {
      await pumpComponent(
        tester,
        const SizedBox(
          width: 200,
          child: TextField(
            decoration: InputDecoration(focusedBorder: OutlineInputBorder(), hintText: "Suchen"),
          ),
        ),
      );

      await expectUnseen(tester, contains('field "Suchen"'));
    });

    testWidgets("fails a field in error whose focused error border is 1 px", (tester) async {
      await pumpComponent(
        tester,
        const SizedBox(
          width: 200,
          child: TextField(
            decoration: InputDecoration(focusedErrorBorder: OutlineInputBorder(), errorText: "Pflichtfeld", hintText: "Suchen"),
          ),
        ),
      );

      await expectUnseen(tester, contains('field "Suchen"'));
    });

    testWidgets("passes a box drawn as a field that shows the focus by its border", (tester) async {
      await pumpComponent(tester, const SizedBox(width: 200, child: _FieldBox(showsFocus: true)));

      await expectFocusVisible(tester);
    });

    testWidgets("fails a box drawn as a field whose border does not show the focus", (tester) async {
      await pumpComponent(tester, const SizedBox(width: 200, child: _FieldBox(showsFocus: false)));

      await expectUnseen(tester, contains("Uhrzeit"));
    });

    testWidgets("fails a field drawn without a border", (tester) async {
      await pumpComponent(
        tester,
        const SizedBox(
          width: 200,
          child: TextField(
            decoration: InputDecoration(border: InputBorder.none, hintText: "Suchen"),
          ),
        ),
      );

      await expectUnseen(tester, contains('field "Suchen"'));
    });

    testWidgets("walks the page shown on top, when the page it covers took the focus as it opened by its address", (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: themeData,
          home: Navigator(
            pages: [
              MaterialPage(
                child: Navigator(
                  pages: [
                    MaterialPage(
                      name: "tour",
                      child: Scaffold(
                        body: InkWell(onTap: () {}, child: const Text("Tour")),
                      ),
                    ),
                  ],
                  onDidRemovePage: (_) {},
                ),
              ),
              MaterialPage(
                child: Scaffold(
                  body: Column(
                    children: [
                      InkWell(onTap: () {}, child: const Text("Nachrichten")),
                      FocusScope(
                        child: InkWell(onTap: () {}, child: const Text("Suche")),
                      ),
                    ],
                  ),
                ),
              ),
            ],
            onDidRemovePage: (_) {},
          ),
        ),
      );
      expect(ModalRoute.of(FocusManager.instance.primaryFocus!.context!)?.settings.name, "tour");

      await expectUnseen(tester, allOf(contains("Nachrichten"), contains("Suche"), isNot(contains("Tour"))));
    });

    testWidgets("walks the dialog on top, not the page under it, when nothing is focused", (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: themeData,
          home: Navigator(
            pages: [
              MaterialPage(
                child: Scaffold(
                  body: InkWell(onTap: () {}, child: const Text("Tour")),
                ),
              ),
              _DialogPage(
                child: InkWell(onTap: () {}, child: const Text("Abbrechen")),
              ),
            ],
            onDidRemovePage: (_) {},
          ),
        ),
      );
      // Nothing focused, as after a page opened by its address.
      for (var step = 0; step < 10 && FocusManager.instance.primaryFocus != FocusManager.instance.rootScope; step++) {
        FocusManager.instance.primaryFocus!.unfocus();
        await tester.pump();
      }
      expect(FocusManager.instance.primaryFocus, FocusManager.instance.rootScope);

      await expectUnseen(tester, allOf(contains("Abbrechen"), isNot(contains("Tour"))));
    });

    testWidgets("leaves nothing focused", (tester) async {
      await pumpComponent(tester, RuviaButton.primary(label: "Buchen", onPressed: () {}));

      await expectFocusVisible(tester);

      expect(FocusManager.instance.primaryFocus, anyOf(isNull, isA<FocusScopeNode>()));
      expect(find.byKey(const Key("ruviaFocusRing")), findsNothing);
    });

    testWidgets("runs in the light theme of expectAccessibleInEveryMode", (tester) async {
      await expectLater(
        () => expectAccessibleInEveryMode(
          tester,
          (theme) => pumpComponent(
            tester,
            InkWell(onTap: () {}, child: const Text("Rollator")),
            theme: theme,
          ),
        ),
        throwsA(isA<TestFailure>().having((failure) => failure.message, "message", contains("the keyboard's focus shows nowhere"))),
      );
    });
  });

  group("useLargeText", () {
    testWidgets("doubles the text until the test ends", (tester) async {
      // Tear-downs run last first, so this one sees the text after useLargeText's.
      addTearDown(() => expect(tester.platformDispatcher.textScaleFactor, 1));
      useLargeText(tester);
      await pumpComponent(tester, const Text("Fahrt"));

      expect(MediaQuery.textScalerOf(tester.element(find.text("Fahrt"))).scale(14), 28);
    });
  });
}

/// A box drawn as a field that takes the keyboard's focus as an `InkWell`, as
/// `RuviaPickerBox` does, and passes it to its border when [showsFocus].
class _FieldBox extends StatefulWidget {
  final bool showsFocus;

  const _FieldBox({required this.showsFocus});

  @override
  State<_FieldBox> createState() => _FieldBoxState();
}

class _FieldBoxState extends State<_FieldBox> {
  bool _focused = false;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: () {},
      onFocusChange: (focused) => setState(() => _focused = focused),
      child: InputDecorator(
        isFocused: widget.showsFocus && _focused,
        decoration: const InputDecoration(labelText: "Uhrzeit"),
        child: const Text("08:15"),
      ),
    );
  }
}

/// A dialog opened as a page of a navigator, as a dialog route at an address is.
class _DialogPage extends Page<void> {
  final Widget child;

  const _DialogPage({required this.child});

  @override
  Route<void> createRoute(BuildContext context) => DialogRoute(
    context: context,
    settings: this,
    builder: (context) => Dialog(child: child),
  );
}
