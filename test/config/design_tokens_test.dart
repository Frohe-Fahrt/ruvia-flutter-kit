import "dart:convert";
import "dart:io";

import "package:flutter/material.dart";
import "package:flutter_test/flutter_test.dart";
import "package:ruvia_kit/ruvia_kit.dart";

// Compares every token of the approved design system (design/tokens.json) with the
// Dart side, so a token changed in one place and not the other fails here.
void main() {
  final tokens = jsonDecode(File("design/tokens.json").readAsStringSync()) as Map<String, dynamic>;

  group("colour tokens", () {
    final colorTokens = [for (final token in tokens["color"]["tokens"]) token as Map<String, dynamic>];
    final byName = {for (final token in colorTokens) token["name"] as String: token["value"] as Map<String, dynamic>};

    test("every colour token has a field in RuviaColors", () {
      expect(byName.keys.toSet(), _colorFields.keys.toSet());
    });

    for (final (mode, colors) in [("light", RuviaColors.light), ("dark", RuviaColors.dark)]) {
      test("RuviaColors.$mode matches the $mode values", () {
        for (final MapEntry(key: name, value: field) in _colorFields.entries) {
          expect(field(colors), _resolveColor(byName, name, mode), reason: "$name ($mode)");
        }
      });
    }
  });

  group("shadow tokens", () {
    final shadowTokens = {for (final token in tokens["shadow"]["tokens"]) token["name"] as String: token["value"] as Map<String, dynamic>};

    test("every shadow token has a field in RuviaColors", () {
      expect(shadowTokens.keys.toSet(), _shadowFields.keys.toSet());
    });

    for (final (mode, colors) in [("light", RuviaColors.light), ("dark", RuviaColors.dark)]) {
      test("RuviaColors.$mode has the $mode shadows", () {
        for (final MapEntry(key: name, value: field) in _shadowFields.entries) {
          expect(field(colors), _parseShadows(shadowTokens[name]![mode] as String), reason: "$name ($mode)");
        }
      });
    }
  });

  group("type tokens", () {
    final styles = [
      for (final group in tokens["type"]["groups"])
        for (final style in group["styles"]) style as Map<String, dynamic>,
    ];

    test("every style has a place in the theme", () {
      expect(styles.map((style) => style["name"]).toSet(), _textStyles.keys.toSet());
    });

    for (final (mode, theme) in [("light", themeData), ("dark", darkThemeData)]) {
      test("the $mode theme sets size, line height, spacing and weight of each style", () {
        for (final token in styles) {
          final name = token["name"] as String;
          final style = _textStyles[name]!(theme)!;
          final fontSize = _px(token["fontSize"]);

          expect(style.fontSize, fontSize, reason: name);
          expect(style.height, closeTo(_px(token["lineHeight"]) / fontSize, 0.0001), reason: name);
          expect(style.letterSpacing ?? 0, token["letterSpacing"] == null ? 0 : _px(token["letterSpacing"]), reason: name);
          expect(style.fontFamily, _families[token["fontWeight"]], reason: name);
          expect(style.fontWeight, isNull, reason: "$name sets its weight by its family");
          expect(style.color, theme.extension<RuviaColors>()!.ink, reason: name);
        }
      });
    }

    test("numbers use tabular figures", () {
      expect(themeData.extension<RuviaTextStyles>()!.number.fontFeatures, contains(const FontFeature.tabularFigures()));
    });
  });

  group("spacing, radius and size tokens", () {
    for (final (group, fields) in [("spacing", _spacing), ("radius", _radius), ("size", _sizes)]) {
      test("every $group token matches its constant", () {
        final values = {for (final token in tokens[group]["tokens"]) token["name"] as String: _px(token["value"])};
        expect(values, fields);
      });
    }
  });

  group("fonts", () {
    test("each Poppins family the theme names is bundled", () {
      for (final file in ["Regular", "Medium", "SemiBold", "Bold"]) {
        expect(File("assets/fonts/Poppins-$file.ttf").existsSync(), isTrue, reason: file);
      }
      expect(File("assets/fonts/OFL.txt").existsSync(), isTrue, reason: "the licence ships with the fonts");
    });
  });
}

final Map<String, Color Function(RuviaColors)> _colorFields = {
  "bg": (c) => c.bg,
  "surface": (c) => c.surface,
  "field": (c) => c.field,
  "line": (c) => c.line,
  "line-strong": (c) => c.lineStrong,
  "track": (c) => c.track,
  "navy": (c) => c.navy,
  "ink": (c) => c.ink,
  "ink-muted": (c) => c.inkMuted,
  "primary": (c) => c.primary,
  "on-primary": (c) => c.onPrimary,
  "mint": (c) => c.mint,
  "mint-soft": (c) => c.mintSoft,
  "gold": (c) => c.gold,
  "gold-soft": (c) => c.goldSoft,
  "star": (c) => c.star,
  "green": (c) => c.green,
  "success-text": (c) => c.successText,
  "error": (c) => c.error,
  "error-text": (c) => c.errorText,
  "error-soft": (c) => c.errorSoft,
  "route": (c) => c.route,
  "stop": (c) => c.stop,
  "on-stop": (c) => c.onStop,
  "scrim": (c) => c.scrim,
  "map-land": (c) => c.mapLand,
  "map-road": (c) => c.mapRoad,
  "map-water": (c) => c.mapWater,
  "map-green": (c) => c.mapGreen,
};

final Map<String, List<BoxShadow> Function(RuviaColors)> _shadowFields = {
  "shadow-card": (c) => c.shadowCard,
  "shadow-sheet": (c) => c.shadowSheet,
  "shadow-float": (c) => c.shadowFloat,
};

final Map<String, TextStyle? Function(ThemeData)> _textStyles = {
  "display": (theme) => theme.textTheme.displaySmall,
  "headline": (theme) => theme.textTheme.headlineSmall,
  "title-lg": (theme) => theme.textTheme.titleLarge,
  "title": (theme) => theme.textTheme.titleMedium,
  "body-lg": (theme) => theme.textTheme.bodyLarge,
  "body": (theme) => theme.textTheme.bodyMedium,
  "label": (theme) => theme.textTheme.labelLarge,
  "caption": (theme) => theme.textTheme.bodySmall,
  "number": (theme) => theme.extension<RuviaTextStyles>()!.number,
};

const Map<int, String> _families = {400: RuviaFonts.regular, 500: RuviaFonts.medium, 600: RuviaFonts.semiBold, 700: RuviaFonts.bold};

const Map<String, double> _spacing = {
  "space-1": RuviaSpacing.space1,
  "space-2": RuviaSpacing.space2,
  "space-3": RuviaSpacing.space3,
  "space-4": RuviaSpacing.space4,
  "space-5": RuviaSpacing.space5,
  "space-6": RuviaSpacing.space6,
  "space-8": RuviaSpacing.space8,
  "space-12": RuviaSpacing.space12,
};

const Map<String, double> _radius = {
  "radius-sm": RuviaRadius.sm,
  "radius-md": RuviaRadius.md,
  "radius-lg": RuviaRadius.lg,
  "radius-xl": RuviaRadius.xl,
  "radius-full": RuviaRadius.full,
};

const Map<String, double> _sizes = {
  "size-control": RuviaSize.control,
  "size-control-sm": RuviaSize.controlSmall,
  "size-icon": RuviaSize.icon,
  "size-icon-sm": RuviaSize.iconSmall,
  "size-avatar": RuviaSize.avatar,
  "size-stop": RuviaSize.stop,
  "size-vehicle": RuviaSize.vehicle,
  "stroke-icon": RuviaSize.strokeIcon,
  "stroke-route": RuviaSize.strokeRoute,
};

double _px(Object? value) => double.parse((value as String).replaceAll("px", ""));

Color _resolveColor(Map<String, Map<String, dynamic>> byName, String name, String mode) {
  final value = byName[name]![mode] as String;
  final reference = RegExp(r"^\{(.+)\}$").firstMatch(value);
  if (reference != null) return _resolveColor(byName, reference.group(1)!, mode);
  return _parseColor(value);
}

Color _parseColor(String value) {
  final rgba = RegExp(r"^rgba\((\d+),\s*(\d+),\s*(\d+),\s*([\d.]+)\)$").firstMatch(value);
  if (rgba != null) {
    return Color.fromRGBO(int.parse(rgba.group(1)!), int.parse(rgba.group(2)!), int.parse(rgba.group(3)!), double.parse(rgba.group(4)!));
  }
  return Color(int.parse("FF${value.substring(1)}", radix: 16));
}

List<BoxShadow> _parseShadows(String value) {
  if (value == "none") return const [];
  return [
    for (final shadow in RegExp(r"(-?\d+)(?:px)? (-?\d+)px (\d+)px (rgba\([^)]+\))").allMatches(value))
      BoxShadow(
        offset: Offset(double.parse(shadow.group(1)!), double.parse(shadow.group(2)!)),
        blurRadius: double.parse(shadow.group(3)!),
        color: _parseColor(shadow.group(4)!),
      ),
  ];
}
