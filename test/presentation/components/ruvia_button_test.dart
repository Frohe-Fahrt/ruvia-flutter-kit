import "package:flutter/material.dart";
import "package:flutter/services.dart";
import "package:flutter_test/flutter_test.dart";
import "package:ruvia_kit/ruvia_kit.dart";
import "package:ruvia_kit/testing.dart";

import "../../helpers/screen_test_harness.dart";

void main() {
  const colors = RuviaColors.light;

  ButtonStyle styleOf(WidgetTester tester) => tester.widget<TextButton>(find.byType(TextButton)).style!;
  Set<WidgetState> none() => <WidgetState>{};

  group("RuviaButton", () {
    for (final (name, button, background, foreground) in [
      ("primary", RuviaButton.primary(label: "Buchen", onPressed: () {}), colors.primary, colors.onPrimary),
      ("secondary", RuviaButton.secondary(label: "Anrufen", onPressed: () {}), colors.surface, colors.ink),
      ("ghost", RuviaButton.ghost(label: "Später", onPressed: () {}), Colors.transparent, colors.ink),
      ("danger", RuviaButton.danger(label: "Stornieren", onPressed: () {}), Colors.transparent, colors.errorText),
      ("emergency", RuviaButton.emergency(label: "Notruf", onPressed: () {}), colors.errorText, colors.onPrimary),
    ]) {
      testWidgets("$name has its background and label colour", (tester) async {
        await pumpComponent(tester, button);

        expect(styleOf(tester).backgroundColor!.resolve(none()), background);
        expect(styleOf(tester).foregroundColor!.resolve(none()), foreground);
      });
    }

    testWidgets("secondary is outlined in line-strong; the others have no border", (tester) async {
      await pumpComponent(tester, RuviaButton.secondary(label: "Anrufen", onPressed: () {}));
      expect(styleOf(tester).side!.resolve(none()), BorderSide(color: colors.lineStrong));

      await pumpComponent(tester, RuviaButton.primary(label: "Buchen", onPressed: () {}));
      expect(styleOf(tester).side!.resolve(none()), BorderSide.none);

      await pumpComponent(tester, RuviaButton.emergency(label: "Notruf", onPressed: () {}));
      expect(styleOf(tester).side!.resolve(none()), BorderSide.none);
    });

    testWidgets("emergency is navy on the light red in the dark theme, and its label reads in both themes", (tester) async {
      double contrast(Color a, Color b) {
        final (light, dark) = a.computeLuminance() > b.computeLuminance() ? (a, b) : (b, a);
        return (light.computeLuminance() + 0.05) / (dark.computeLuminance() + 0.05);
      }

      await pumpComponent(
        tester,
        RuviaButton.emergency(label: "Notruf", onPressed: () {}),
        theme: darkThemeData,
      );

      final background = styleOf(tester).backgroundColor!.resolve(none())!;
      final foreground = styleOf(tester).foregroundColor!.resolve(none())!;
      expect([background, foreground], [RuviaColors.dark.errorText, Palette.navy]);
      expect(contrast(background, foreground), greaterThanOrEqualTo(4.5));
      expect(contrast(colors.errorText, colors.onPrimary), greaterThanOrEqualTo(4.5));
    });

    testWidgets("is 48 high, and 40 when small", (tester) async {
      await pumpComponent(tester, RuviaButton.primary(label: "Buchen", onPressed: () {}));
      expect(tester.getSize(find.byType(TextButton)).height, 48);

      await pumpComponent(tester, RuviaButton.primary(label: "Buchen", onPressed: () {}, small: true));
      expect(tester.getSize(find.byType(TextButton)).height, 40);
    });

    testWidgets("spans the width inside a SizedBox(width: double.infinity), and hugs its label without one", (tester) async {
      await pumpComponent(
        tester,
        SizedBox(
          width: 300,
          child: Column(
            children: [
              SizedBox(
                width: double.infinity,
                child: RuviaButton.primary(key: const Key("wide"), label: "Buchen", onPressed: () {}),
              ),
              RuviaButton.primary(key: const Key("narrow"), label: "Buchen", onPressed: () {}),
            ],
          ),
        ),
      );

      final wide = find.descendant(of: find.byKey(const Key("wide")), matching: find.byType(TextButton));
      final narrow = find.descendant(of: find.byKey(const Key("narrow")), matching: find.byType(TextButton));
      expect(tester.getSize(wide).width, 300);
      expect(tester.getSize(narrow).width, lessThan(300));
    });

    testWidgets("calls onPressed when tapped", (tester) async {
      var taps = 0;
      await pumpComponent(tester, RuviaButton.primary(label: "Buchen", onPressed: () => taps++));

      await tester.tap(find.text("Buchen"));

      expect(taps, 1);
    });

    testWidgets("shows a spinner in place of its label while loading, keeps the label for screen readers and ignores taps", (tester) async {
      final semantics = tester.ensureSemantics();
      var taps = 0;
      await pumpComponent(tester, RuviaButton.primary(label: "Buchen", onPressed: () => taps++, loading: true));

      expect(tester.widget<Opacity>(find.ancestor(of: find.text("Buchen"), matching: find.byType(Opacity))).opacity, 0);
      expect(find.byType(Spinner), findsOneWidget);
      expect(tester.widget<CircularProgressIndicator>(find.byType(CircularProgressIndicator)).valueColor!.value, colors.onPrimary);
      expect(find.bySemanticsLabel("Buchen"), findsOneWidget);

      await tester.tap(find.byType(TextButton));
      expect(taps, 0);
      semantics.dispose();
    });

    testWidgets("draws its spinner in its label colour while loading", (tester) async {
      for (final (button, foreground) in [
        (RuviaButton.secondary(label: "Anrufen", onPressed: () {}, loading: true), colors.ink),
        (RuviaButton.danger(label: "Stornieren", onPressed: () {}, loading: true), colors.errorText),
      ]) {
        await pumpComponent(tester, button);

        expect(tester.widget<CircularProgressIndicator>(find.byType(CircularProgressIndicator)).valueColor!.value, foreground);
      }
    });

    testWidgets("draws its spinner in the muted ink of a disabled button while loading, so it shows on the grey", (tester) async {
      await pumpComponent(tester, const RuviaButton.primary(label: "Importieren", onPressed: null, loading: true));

      expect(tester.widget<CircularProgressIndicator>(find.byType(CircularProgressIndicator)).valueColor!.value, colors.inkMuted);
    });

    for (final small in [false, true]) {
      final height = small ? 40.0 : 48.0;

      testWidgets("keeps its width while loading, $height high, so the buttons beside it stay where they are", (tester) async {
        for (final icon in [null, Icons.event_repeat]) {
          await pumpComponent(tester, RuviaButton.primary(label: "Neu einplanen", icon: icon, onPressed: () {}, small: small));
          final width = tester.getSize(find.byType(TextButton)).width;

          await pumpComponent(tester, RuviaButton.primary(label: "Neu einplanen", icon: icon, onPressed: () {}, small: small, loading: true));

          expect(tester.getSize(find.byType(TextButton)), Size(width, height));
        }
      });

      testWidgets("leaves room around its spinner while loading, $height high", (tester) async {
        await pumpComponent(tester, RuviaButton.primary(label: "Neu einplanen", onPressed: () {}, small: small, loading: true));

        final button = tester.getRect(find.byType(TextButton));
        final spinner = tester.getRect(find.byType(CircularProgressIndicator));
        expect(spinner.center, button.center);
        expect(spinner.top - button.top, greaterThanOrEqualTo(11));
        expect(button.bottom - spinner.bottom, greaterThanOrEqualTo(11));
        expect(spinner.left - button.left, greaterThan(spinner.width));
      });
    }

    testWidgets("is named for screen readers by its semantics label, with and without an icon, and while loading", (tester) async {
      final semantics = tester.ensureSemantics();

      await pumpComponent(tester, RuviaButton.secondary(label: "Bearbeiten", semanticsLabel: "„Glätte“ bearbeiten", onPressed: () {}));
      expect(find.text("Bearbeiten"), findsOneWidget);
      expect(tester.getSemantics(find.byType(TextButton)).label, "„Glätte“ bearbeiten");

      await pumpComponent(tester, RuviaButton.secondary(label: "Bearbeiten", icon: Icons.edit, semanticsLabel: "„Glätte“ bearbeiten", onPressed: () {}));
      expect(tester.getSemantics(find.byType(TextButton)).label, "„Glätte“ bearbeiten");

      await pumpComponent(tester, RuviaButton.secondary(label: "Bearbeiten", semanticsLabel: "„Glätte“ bearbeiten", loading: true, onPressed: () {}));
      expect(tester.getSemantics(find.byType(TextButton)).label, "„Glätte“ bearbeiten");
      semantics.dispose();
    });

    testWidgets("is named by its label without a semantics label", (tester) async {
      final semantics = tester.ensureSemantics();

      await pumpComponent(tester, RuviaButton.secondary(label: "Bearbeiten", icon: Icons.edit, onPressed: () {}));

      expect(tester.getSemantics(find.byType(TextButton)).label, "Bearbeiten");
      semantics.dispose();
    });

    testWidgets("is greyed out in track and ink-muted when disabled", (tester) async {
      await pumpComponent(tester, const RuviaButton.primary(label: "Buchen", onPressed: null));

      final disabled = {WidgetState.disabled};
      expect(styleOf(tester).backgroundColor!.resolve(disabled), colors.track);
      expect(styleOf(tester).foregroundColor!.resolve(disabled), colors.inkMuted);
      expect(tester.widget<TextButton>(find.byType(TextButton)).enabled, isFalse);
    });

    testWidgets("puts an icon before the label", (tester) async {
      await pumpComponent(tester, RuviaButton.secondary(label: "Anrufen", icon: Icons.call, onPressed: () {}));

      expect(tester.getTopLeft(find.byIcon(Icons.call)).dx, lessThan(tester.getTopLeft(find.text("Anrufen")).dx));
      expect(tester.getSize(find.byIcon(Icons.call)), const Size(20, 20));
    });

    testWidgets("draws a primary focus ring 2 px off the button when focused by keyboard", (tester) async {
      await pumpComponent(tester, RuviaButton.primary(label: "Buchen", onPressed: () {}));
      final ring = find.descendant(of: find.byType(RuviaButton), matching: find.byType(DecoratedBox));
      expect(ring, findsNothing);

      await tester.sendKeyEvent(LogicalKeyboardKey.tab);
      await tester.pump();

      final border = (tester.widget<DecoratedBox>(ring).decoration as BoxDecoration).border! as Border;
      expect(border.top, BorderSide(color: colors.primary, width: 2));
      expect(tester.getSize(ring), tester.getSize(find.byType(TextButton)) + const Offset(8, 8));
    });
  });

  group("accessibility", () {
    testWidgets("passes the accessibility checks in light and dark, and with text at 200 %", (tester) async {
      await expectAccessibleInEveryMode(
        tester,
        (theme) => pumpComponent(
          tester,
          Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              RuviaButton.primary(label: "Buchen", onPressed: () {}),
              RuviaButton.secondary(label: "Anrufen", onPressed: () {}),
              RuviaButton.ghost(label: "Später", onPressed: () {}),
              RuviaButton.danger(label: "Stornieren", onPressed: () {}),
              RuviaButton.emergency(label: "Notruf", onPressed: () {}),
              RuviaButton.primary(label: "Buchen", onPressed: () {}, loading: true),
              const RuviaButton.secondary(label: "Anrufen", onPressed: null),
            ],
          ),
          theme: theme,
        ),
      );
    });
  });
}
