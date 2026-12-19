import "package:flutter/cupertino.dart";
import "package:flutter/material.dart";
import "package:flutter/services.dart";
import "package:flutter_test/flutter_test.dart";
import "package:ruvia_kit/ruvia_kit.dart";

void main() {
  group("themeData", () {
    for (final (mode, theme, colors, brightness) in [
      ("light", themeData, RuviaColors.light, Brightness.light),
      ("dark", darkThemeData, RuviaColors.dark, Brightness.dark),
    ]) {
      test("$mode maps the colour roles the brand book names", () {
        final scheme = theme.colorScheme;

        expect(scheme.brightness, brightness);
        expect(scheme.primary, colors.primary);
        expect(scheme.onPrimary, colors.onPrimary);
        expect(scheme.surface, colors.surface);
        expect(scheme.onSurface, colors.ink);
        expect(scheme.onSurfaceVariant, colors.inkMuted);
        expect(scheme.outline, colors.lineStrong);
        expect(scheme.outlineVariant, colors.line);
        expect(scheme.error, colors.error);
        expect(theme.scaffoldBackgroundColor, colors.bg);
      });

      test("$mode carries the RUVIA colours and text styles as extensions", () {
        expect(theme.extension<RuviaColors>(), colors);
        expect(theme.extension<RuviaTextStyles>()!.number.color, colors.ink);
      });

      test("$mode draws fields on the field surface with a line-strong border, primary on focus", () {
        final inputs = theme.inputDecorationTheme;

        expect(inputs.fillColor, colors.field);
        expect((inputs.enabledBorder! as OutlineInputBorder).borderSide, BorderSide(color: colors.lineStrong));
        expect((inputs.focusedBorder! as OutlineInputBorder).borderSide, BorderSide(color: colors.primary, width: 2));
        expect((inputs.errorBorder! as OutlineInputBorder).borderSide, BorderSide(color: colors.error));
        expect(inputs.errorStyle!.color, colors.errorText);
      });

      test("$mode puts sheets on the surface, through the theme", () {
        expect(theme.bottomSheetTheme.backgroundColor, colors.surface);
        expect(theme.bottomSheetTheme.modalBackgroundColor, colors.surface);
      });

      testWidgets("$mode rings an icon button the keyboard focuses in primary", (tester) async {
        await tester.pumpWidget(
          MaterialApp(
            theme: theme,
            home: Scaffold(
              body: IconButton(onPressed: () {}, tooltip: "Mehr", icon: const Icon(Icons.add)),
            ),
          ),
        );
        BorderSide sideOf() =>
            (tester.widget<Material>(find.descendant(of: find.byType(IconButton), matching: find.byType(Material))).shape! as OutlinedBorder).side;
        expect(sideOf(), BorderSide.none);

        await tester.sendKeyEvent(LogicalKeyboardKey.tab);
        await tester.pump();

        expect(sideOf(), BorderSide(color: colors.primary, width: 2));
      });

      for (final (kind, button, unfocused) in [
        ("text", (Function()? onPressed) => TextButton(onPressed: onPressed, child: const Text("Später")), BorderSide.none),
        ("elevated", (Function()? onPressed) => ElevatedButton(onPressed: onPressed, child: const Text("Später")), BorderSide.none),
        ("outlined", (Function()? onPressed) => OutlinedButton(onPressed: onPressed, child: const Text("Später")), BorderSide(color: colors.lineStrong)),
      ]) {
        testWidgets("$mode rings a $kind button the keyboard focuses in primary", (tester) async {
          await tester.pumpWidget(
            MaterialApp(
              theme: theme,
              home: Scaffold(body: button(() {})),
            ),
          );
          BorderSide sideOf() =>
              (tester
                          .widget<Material>(
                            find.descendant(of: find.byWidgetPredicate((widget) => widget is ButtonStyleButton), matching: find.byType(Material)),
                          )
                          .shape!
                      as OutlinedBorder)
                  .side;
          expect(sideOf(), unfocused);

          await tester.sendKeyEvent(LogicalKeyboardKey.tab);
          await tester.pump();

          expect(sideOf(), BorderSide(color: colors.primary, width: 2));
        });
      }

      testWidgets("$mode edges a disabled outlined button in line", (tester) async {
        await tester.pumpWidget(
          MaterialApp(
            theme: theme,
            home: const Scaffold(body: OutlinedButton(onPressed: null, child: Text("Später"))),
          ),
        );

        final material = tester.widget<Material>(find.descendant(of: find.byType(OutlinedButton), matching: find.byType(Material)));
        expect((material.shape! as OutlinedBorder).side, BorderSide(color: colors.line));
      });
    }

    test("Poppins is the default family", () {
      expect(themeData.textTheme.bodyLarge!.fontFamily, RuviaFonts.regular);
      expect(themeData.textTheme.headlineSmall!.fontFamily, RuviaFonts.bold);
    });
  });

  group("ruviaThemeData", () {
    test("in the browser a click shows no ripple and every platform shows a new page at once", () {
      final theme = ruviaThemeData(web: true);

      expect(theme.splashFactory, NoSplash.splashFactory);

      for (final platform in TargetPlatform.values) {
        expect(theme.pageTransitionsTheme.builders[platform]!.transitionDuration, Duration.zero, reason: platform.name);
      }
    });

    test("on a phone a tap ripples and a page slides in", () {
      final theme = ruviaThemeData(web: false);

      expect(theme.splashFactory, isNot(NoSplash.splashFactory));
      expect(theme.pageTransitionsTheme.builders[TargetPlatform.iOS], isA<CupertinoPageTransitionsBuilder>());
    });

    test("in dark it holds the dark colours", () {
      final theme = ruviaThemeData(brightness: Brightness.dark, web: true);

      expect(theme.extension<RuviaColors>(), RuviaColors.dark);
      expect(theme.colorScheme.brightness, Brightness.dark);
    });

    for (final (place, web, oldPageAfterOneFrame) in [("in the browser", true, findsNothing), ("on a phone", false, findsOneWidget)]) {
      testWidgets("$place a pushed page ${web ? "replaces the page at once" : "slides over the page"}", (tester) async {
        final navigatorKey = GlobalKey<NavigatorState>();
        await tester.pumpWidget(
          MaterialApp(
            navigatorKey: navigatorKey,
            theme: ruviaThemeData(web: web),
            home: const Text("First page"),
          ),
        );

        navigatorKey.currentState!.push(MaterialPageRoute<void>(builder: (_) => const Text("Second page")));
        await tester.pump();
        await tester.pump();

        expect(find.text("Second page"), findsOneWidget);
        expect(find.text("First page"), oldPageAfterOneFrame);
      });
    }
  });

  group("RuviaColors", () {
    testWidgets("of reads the colours of the theme around the context", (tester) async {
      late RuviaColors colors;
      await tester.pumpWidget(
        MaterialApp(
          theme: darkThemeData,
          home: Builder(
            builder: (context) {
              colors = RuviaColors.of(context);
              return const SizedBox.shrink();
            },
          ),
        ),
      );

      expect(colors, RuviaColors.dark);
    });

    test("lerp blends two modes", () {
      final halfway = RuviaColors.light.lerp(RuviaColors.dark, 0.5);

      expect(halfway.bg, Color.lerp(Palette.bgLight, Palette.bgDark, 0.5));
      expect(halfway.star, Color.lerp(Palette.starLight, Palette.gold, 0.5));
      expect(RuviaColors.light.lerp(null, 0.5), RuviaColors.light);
    });

    test("copyWith replaces the colours it is given and keeps the rest", () {
      final copy = RuviaColors.light.copyWith(star: Palette.gold);

      expect(copy.star, Palette.gold);
      expect(copy.gold, Palette.gold);
      expect(copy.bg, Palette.bgLight);
      expect(RuviaColors.light.copyWith().star, Palette.starLight);
    });
  });
}
