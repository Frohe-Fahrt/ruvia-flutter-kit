import "package:flutter/painting.dart";
import "package:flutter_test/flutter_test.dart";
import "package:ruvia_kit/ruvia_kit.dart";

double _contrast(Color a, Color b) {
  final (lighter, darker) = a.computeLuminance() > b.computeLuminance() ? (a, b) : (b, a);
  return (lighter.computeLuminance() + 0.05) / (darker.computeLuminance() + 0.05);
}

void main() {
  for (final (mode, c) in [("light", RuviaColors.light), ("dark", RuviaColors.dark)]) {
    group("RuviaColors.$mode", () {
      // WCAG 1.4.3: text at 4.5:1 on every ground it is set on.
      final texts = <String, (Color, List<Color>)>{
        "ink": (c.ink, [c.bg, c.surface, c.field, c.track, c.mintSoft, c.goldSoft, c.errorSoft]),
        "ink-muted": (c.inkMuted, [c.bg, c.surface, c.field, c.track]),
        "success-text": (c.successText, [c.bg, c.surface, c.field, c.mintSoft]),
        "error-text": (c.errorText, [c.bg, c.surface, c.field, c.errorSoft]),
        "on-primary": (c.onPrimary, [c.primary]),
      };
      for (final MapEntry(key: name, value: (text, grounds)) in texts.entries) {
        test("$name reads at 4.5:1 on each ground it is set on", () {
          for (final ground in grounds) {
            expect(_contrast(text, ground), greaterThanOrEqualTo(4.5), reason: "$name on $ground");
          }
        });
      }

      // WCAG 1.4.11: what marks a control or a sign at 3:1 to what is around it.
      final marks = <String, (Color, List<Color>)>{
        "line-strong": (c.lineStrong, [c.bg, c.surface, c.field, c.track]),
        "error": (c.error, [c.bg, c.surface, c.field]),
        "primary": (c.primary, [c.bg, c.surface, c.field]),
        "star": (c.star, [c.surface, c.field]),
        "stop": (c.stop, [c.bg, c.surface, c.field]),
        "on-stop": (c.onStop, [c.stop]),
      };
      for (final MapEntry(key: name, value: (mark, grounds)) in marks.entries) {
        test("$name stands out at 3:1 from each ground it is drawn on", () {
          for (final ground in grounds) {
            expect(_contrast(mark, ground), greaterThanOrEqualTo(3), reason: "$name on $ground");
          }
        });
      }
    });
  }
}
