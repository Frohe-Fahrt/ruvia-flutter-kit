/// Helpers for the tests of apps that use the kit. Import it from tests only.
library;

import "package:flutter/cupertino.dart";
import "package:flutter/material.dart";
import "package:flutter/foundation.dart";
import "package:flutter/gestures.dart";
import "package:flutter_test/flutter_test.dart";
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

/// Sets the `RuviaTimeField` [field] finds to [hour]:[minute]: types the time into a
/// typed field and presses Enter, or opens the wheels, turns them and takes the time
/// with "Übernehmen".
Future<void> pickRuviaTime(WidgetTester tester, Finder field, int hour, int minute) async {
  final typed = find.descendant(of: field, matching: find.byType(EditableText));
  if (typed.evaluate().isEmpty) return _pickOnWheel(tester, field, DateTime(2000, 1, 1, hour, minute));

  await tester.ensureVisible(typed);
  await tester.enterText(typed, "${hour.toString().padLeft(2, "0")}:${minute.toString().padLeft(2, "0")}");
  await tester.testTextInput.receiveAction(TextInputAction.done);
  await tester.pumpAndSettle();
}

/// Sets the `RuviaDateField` [field] finds to [day]: opens it, and turns the wheels to
/// [day] and takes it with "Übernehmen", or types [day] into the calendar's input and
/// takes it with "OK".
Future<void> pickRuviaDate(WidgetTester tester, Finder field, DateTime day) async {
  await _open(tester, field);
  final calendar = find.byType(DatePickerDialog);
  if (calendar.evaluate().isEmpty) return _turnWheel(tester, day);

  final localizations = MaterialLocalizations.of(tester.element(calendar));
  await tester.tap(find.descendant(of: calendar, matching: find.byTooltip(localizations.inputDateModeButtonLabel)));
  await tester.pumpAndSettle();
  await tester.enterText(find.descendant(of: calendar, matching: find.byType(TextField)), localizations.formatCompactDate(day));
  await tester.tap(find.descendant(of: calendar, matching: find.text(localizations.okButtonLabel)));
  await tester.pumpAndSettle();
}

/// Empties the `RuviaTimeField` or `RuviaDateField` [field] finds by its button.
Future<void> clearRuviaField(WidgetTester tester, Finder field) async {
  await tester.tap(find.descendant(of: field, matching: find.byKey(const Key("ruviaPickerClear"))));
  await tester.pump();
}

Future<void> _pickOnWheel(WidgetTester tester, Finder field, DateTime value) async {
  await _open(tester, field);
  await _turnWheel(tester, value);
}

// Taps the box itself, not the label above it or the help below it.
Future<void> _open(WidgetTester tester, Finder field) async {
  final box = find.descendant(of: field, matching: find.byType(InputDecorator), matchRoot: true).first;
  await tester.ensureVisible(box);
  await tester.tap(box);
  await tester.pumpAndSettle();
}

// Turns the wheels as a hand would end up, by the value they report, without dragging
// them row by row.
Future<void> _turnWheel(WidgetTester tester, DateTime value) async {
  tester.widget<CupertinoDatePicker>(find.byKey(const Key("ruviaWheel"))).onDateTimeChanged(value);
  await tester.tap(find.byKey(const Key("ruviaWheelApply")));
  await tester.pumpAndSettle();
}
