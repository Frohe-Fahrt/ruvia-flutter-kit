/// Helpers for the tests of apps that use the kit. Import it from tests only.
library;

import "package:flutter/foundation.dart";
import "package:flutter/gestures.dart";
import "package:flutter/widgets.dart";
import "package:maplibre_gl/maplibre_gl.dart";

/// Makes every `RuviaAreaMap` and `RuviaAreaSketchMap` draw an empty box in place of
/// MapLibre, which needs a native view or maplibre-gl-js, and a widget test has neither.
/// Returns the function that undoes it, for `addTearDown`.
VoidCallback useMapPlaceholder() {
  final previous = MapLibrePlatform.createInstance;
  MapLibrePlatform.createInstance = _PlaceholderMapLibrePlatform.new;
  return () => MapLibrePlatform.createInstance = previous;
}

// The view is never created, so MapLibreMap never builds a controller and calls nothing
// else on its platform.
class _PlaceholderMapLibrePlatform extends MapLibrePlatform {
  @override
  Widget buildView(
    Map<String, dynamic> creationParams,
    OnPlatformViewCreatedCallback onPlatformViewCreated,
    Set<Factory<OneSequenceGestureRecognizer>>? gestureRecognizers,
  ) {
    return const SizedBox.expand(key: Key("ruviaMapPlaceholder"));
  }

  @override
  Never noSuchMethod(Invocation invocation) => throw UnsupportedError("A placeholder map answers no call.");
}
