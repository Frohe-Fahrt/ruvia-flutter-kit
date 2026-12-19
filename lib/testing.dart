/// Helpers for the tests of apps that use the kit. Import it from tests only.
library;

import "dart:async";
import "dart:ui" show SemanticsAction, Tristate;

import "package:flutter/cupertino.dart";
import "package:flutter/material.dart";
import "package:flutter/foundation.dart";
import "package:flutter/gestures.dart";
import "package:flutter/semantics.dart";
import "package:flutter/services.dart";
import "package:flutter_test/flutter_test.dart";
import "package:maplibre_gl/maplibre_gl.dart";
import "package:ruvia_kit/config/ruvia_colors.dart";
import "package:ruvia_kit/config/theme_data.dart";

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

/// Expects what [tester] shows to pass the checks of WCAG 2.1 AA that a widget test can
/// make: every tap target has a label (1.1.1, 4.1.2), takes the keyboard's focus (2.1.1),
/// and every text reads at a contrast of 4.5:1, or 3:1 when large (1.4.3).
Future<void> expectAccessible(WidgetTester tester) async {
  final semantics = tester.ensureSemantics();
  try {
    await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
    await expectLater(tester, meetsGuideline(focusableTapTargetGuideline));
    await expectLater(tester, meetsGuideline(const _TextContrastGuideline()));
  } finally {
    semantics.dispose();
  }
}

/// Pumps a screen by [pump] in the light theme, in the dark theme, and in the light theme
/// with text at 200 %, and expects each to pass [expectAccessible]. [pump] builds the
/// screen with the theme it is given.
Future<void> expectAccessibleInEveryMode(WidgetTester tester, Future<void> Function(ThemeData theme) pump) async {
  for (final (theme, large) in [(themeData, false), (darkThemeData, false), (themeData, true)]) {
    if (large) useLargeText(tester);
    await pump(theme);
    // The theme fades from the one before, and the surfaces after it; a spinner never
    // settles, so time runs on in steps.
    for (var step = 0; step < 5; step++) {
      await tester.pump(const Duration(milliseconds: 200));
    }
    await expectAccessible(tester);
    if (theme == themeData && !large) await expectFocusVisible(tester);
  }
}

/// Moves the keyboard's focus with Tab through every stop of what [tester] shows, and
/// expects each stop to show it (WCAG 2.4.7, at 3:1 as 1.4.11 asks): the kit's ring of a
/// `RuviaFocusRing`, a button's own edge in primary at 2 px (`RuviaFocusRing.side`), or a
/// field's focused border. Leaves nothing focused.
Future<void> expectFocusVisible(WidgetTester tester) async {
  _focusPageShown();
  await tester.pump();
  final unseen = <String>[];
  final visited = <FocusNode>{};
  for (var press = 0; press < 300; press++) {
    await tester.sendKeyEvent(LogicalKeyboardKey.tab);
    await tester.pump();
    final node = FocusManager.instance.primaryFocus;
    if (node == null || node is FocusScopeNode || node.context == null || !visited.add(node)) break;
    if (!_showsFocus(node)) unseen.add(_describe(node));
  }
  FocusManager.instance.primaryFocus?.unfocus();
  await tester.pump();
  expect(unseen, isEmpty, reason: "the keyboard's focus shows nowhere on these stops, which need a RuviaFocusRing");
}

// After a page opened by its address, nothing may hold the focus, or a page it covers,
// which is not laid out; Tab would then sort what is not laid out. A page the navigator
// opens takes the focus, so the walk starts on the page shown on top.
void _focusPageShown() {
  final manager = FocusManager.instance;
  final primary = manager.primaryFocus;
  if (primary != null && primary != manager.rootScope && primary.context != null && _isShown(primary.context!)) return;
  final pages = [
    for (final node in manager.rootScope.descendants)
      if (node is FocusScopeNode && node.context != null && _isPageShown(node)) node,
  ];
  // The innermost: a page of a navigator inside another page.
  pages.sort((a, b) => b.ancestors.length.compareTo(a.ancestors.length));
  pages.firstOrNull?.requestFocus();
}

bool _isShown(BuildContext context) => find.byElementPredicate((element) => element == context).evaluate().isNotEmpty;

// A page's own scope: the outermost of its route, inside a scope of another route or of none.
// Only the current route of a navigator counts: a page under a dialog is shown too.
bool _isPageShown(FocusScopeNode node) {
  final route = ModalRoute.of(node.context!);
  final outer = node.enclosingScope?.context;
  final ownScope = outer == null || ModalRoute.of(outer) != route;
  return route != null && route.isCurrent && ownScope && _isShown(node.context!);
}

// The ring shows only around what holds the keyboard's focus, so any ring on screen
// is this stop's.
bool _showsFocus(FocusNode node) {
  final element = node.context! as Element;
  if (find.byKey(const Key("ruviaFocusRing")).evaluate().isNotEmpty || _edgedInPrimary(element)) return true;

  final field = element.findAncestorWidgetOfExactType<InputDecorator>() ?? _decoratorBelow(element);
  return field != null && _bordersFocus(element, field);
}

// A Material button's own edge, as `RuviaFocusRing.side` draws it.
bool _edgedInPrimary(Element element) {
  final material = element.findAncestorWidgetOfExactType<Material>();
  final side = switch (material?.shape) {
    final OutlinedBorder shape => shape.side,
    _ => BorderSide.none,
  };
  return side.width >= 2 && side.color == RuviaColors.of(element).primary;
}

// A box drawn as a field, such as `RuviaPickerBox`, holds its field below its focus.
InputDecorator? _decoratorBelow(Element element) {
  InputDecorator? found;
  void visit(Element child) {
    if (child.widget case final InputDecorator decorator) found = decorator;
    if (found == null) child.visitChildren(visit);
  }

  element.visitChildren(visit);
  return found;
}

// A field shows the focus by a border of 2 px, the theme's focused border.
bool _bordersFocus(BuildContext context, InputDecorator field) {
  if (!field.isFocused || field.decoration.border == InputBorder.none) return false;
  final decoration = field.decoration.applyDefaults(Theme.of(context).inputDecorationTheme);
  final border = decoration.errorText == null && decoration.error == null ? decoration.focusedBorder : decoration.focusedErrorBorder;
  return (border?.borderSide.width ?? 0) >= 2;
}

String _describe(FocusNode node) {
  final context = node.context! as Element;
  final texts = <String>[];
  void collect(Element element) {
    final widget = element.widget;
    if (widget is Text && widget.data != null) texts.add(widget.data!);
    if (widget is Icon && widget.icon != null) texts.add("icon ${widget.icon!.codePoint.toRadixString(16)}");
    element.visitChildren(collect);
  }

  context.visitChildren(collect);
  Key? key;
  context.visitAncestorElements((element) {
    key = element.widget.key;
    return key == null || key is GlobalKey;
  });
  final tooltip = context.findAncestorWidgetOfExactType<Tooltip>()?.message;
  final field = context.findAncestorWidgetOfExactType<InputDecorator>()?.decoration;
  final fieldName = field?.labelText ?? field?.hintText;
  return [
    "${context.findAncestorWidgetOfExactType<InkWell>() != null ? "InkWell" : context.widget.runtimeType}",
    if (fieldName != null) "field \"$fieldName\"",
    if (key != null) "$key",
    if (tooltip != null) "tooltip \"$tooltip\"",
    if (texts.isNotEmpty) "\"${texts.take(3).join(" ")}\"",
    "at ${node.rect}",
  ].join(" ");
}

/// Every tap target takes the keyboard's focus, so it can be reached with Tab and used
/// with Enter or Space: a bare `GestureDetector` fails it, an `InkWell` passes.
const AccessibilityGuideline focusableTapTargetGuideline = _FocusableTapTargetGuideline();

class _FocusableTapTargetGuideline extends AccessibilityGuideline {
  const _FocusableTapTargetGuideline();

  @override
  String get description => "Tappable widgets take the keyboard's focus";

  @override
  FutureOr<Evaluation> evaluate(WidgetTester tester) {
    final navigators = tester.elementList(find.byType(Navigator));
    final dismissLabel = navigators.isEmpty ? null : Localizations.of<MaterialLocalizations>(navigators.first, MaterialLocalizations)?.modalBarrierDismissLabel;
    var result = const Evaluation.pass();
    for (final view in tester.binding.renderViews) {
      result += _traverse(view.owner!.semanticsOwner!.rootSemanticsNode!, dismissLabel);
    }
    return result;
  }

  Evaluation _traverse(SemanticsNode node, String? dismissLabel) {
    var result = const Evaluation.pass();
    node.visitChildren((child) {
      result += _traverse(child, dismissLabel);
      return true;
    });
    if (node.isMergedIntoParent) return result;

    final data = node.getSemanticsData();
    final tappable = data.hasAction(SemanticsAction.tap) || data.hasAction(SemanticsAction.longPress);
    // A modal barrier, which dismisses, and a sheet's drag handle, which Material names as
    // the barrier, close with Escape instead.
    final closesModal = data.hasAction(SemanticsAction.dismiss) || (dismissLabel != null && data.label == dismissLabel);
    if (!tappable || closesModal || data.flagsCollection.isFocused != Tristate.none) return result;

    return result + Evaluation.fail("$node: expected tappable node to take the keyboard's focus, but it cannot.");
  }
}

// WCAG 1.4.3 asks no contrast of a logotype, which a screen reader hears as an image.
// The lint guards app code; this library is imported from tests only.
// ignore: invalid_use_of_visible_for_testing_member
class _TextContrastGuideline extends MinimumTextContrastGuideline {
  const _TextContrastGuideline();

  @override
  bool shouldSkipNode(SemanticsData data) => super.shouldSkipNode(data) || data.flagsCollection.isImage;
}

/// Shows text [scale] times its size until the test ends, as a person sees it who
/// enlarges the text in their system or browser (WCAG 1.4.4: 200 % without loss).
void useLargeText(WidgetTester tester, {double scale = 2}) {
  tester.platformDispatcher.textScaleFactorTestValue = scale;
  addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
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
