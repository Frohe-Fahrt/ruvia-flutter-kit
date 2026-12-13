@TestOn("browser")
library;

import "package:flutter/material.dart";
import "package:flutter_test/flutter_test.dart";
import "package:ruvia_kit/ruvia_kit.dart";

void main() {
  test("the themes in the browser show no tap ripple and no page transition", () {
    for (final theme in [themeData, darkThemeData]) {
      expect(theme.splashFactory, NoSplash.splashFactory);
      expect(theme.pageTransitionsTheme.builders[TargetPlatform.macOS]!.transitionDuration, Duration.zero);
    }
  });
}
