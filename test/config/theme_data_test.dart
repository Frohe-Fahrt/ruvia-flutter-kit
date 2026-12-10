import "package:flutter/material.dart";
import "package:flutter_test/flutter_test.dart";
import "package:ruvia_kit/ruvia_kit.dart";

void main() {
  group("RuviaTheme", () {
    for (final (mode, theme, colors, brightness) in [
      ("light", RuviaTheme.light, RuviaColors.light, Brightness.light),
      ("dark", RuviaTheme.dark, RuviaColors.dark, Brightness.dark),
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
    }

    test("Poppins is the default family", () {
      expect(RuviaTheme.light.textTheme.bodyLarge!.fontFamily, RuviaFonts.regular);
      expect(RuviaTheme.light.textTheme.headlineSmall!.fontFamily, RuviaFonts.bold);
    });
  });

  group("RuviaColors", () {
    testWidgets("of reads the colours of the theme around the context", (tester) async {
      late RuviaColors colors;
      await tester.pumpWidget(
        MaterialApp(
          theme: RuviaTheme.dark,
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
      expect(RuviaColors.light.lerp(null, 0.5), RuviaColors.light);
    });
  });
}
