import "package:flutter/material.dart";
import "package:flutter_test/flutter_test.dart";
import "package:ruvia_kit/ruvia_kit.dart";

import "../../../helpers/screen_test_harness.dart";

void main() {
  Future<BuildContext> contextIn(WidgetTester tester, {Locale locale = const Locale("de")}) async {
    late BuildContext context;
    await pumpLocalizedScreen(
      tester,
      Builder(
        builder: (builderContext) {
          context = builderContext;
          return const SizedBox.shrink();
        },
      ),
      locale: locale,
    );
    return context;
  }

  group("minutes", () {
    test("rounds a walk up to whole minutes", () {
      expect(RuviaWalk.minutes(202), 4);
      expect(RuviaWalk.minutes(180), 3);
      expect(RuviaWalk.minutes(181), 4);
    });

    test("is at least one minute", () {
      expect(RuviaWalk.minutes(0), 1);
      expect(RuviaWalk.minutes(6), 1);
      expect(RuviaWalk.minutes(60), 1);
    });
  });

  group("distance", () {
    testWidgets("rounds metres to ten, at least ten", (tester) async {
      final context = await contextIn(tester);

      expect(RuviaWalk.distance(context, 266), "270 m");
      expect(RuviaWalk.distance(context, 264), "260 m");
      expect(RuviaWalk.distance(context, 8), "10 m");
      expect(RuviaWalk.distance(context, 0), "10 m");
    });

    testWidgets("writes a kilometre and more to a tenth, in the language's decimals", (tester) async {
      final context = await contextIn(tester);

      expect(RuviaWalk.distance(context, 994), "990 m");
      expect(RuviaWalk.distance(context, 996), "1 km");
      expect(RuviaWalk.distance(context, 1240), "1,2 km");
      expect(RuviaWalk.distance(context, 1960), "2 km");
    });

    testWidgets("writes English decimals in English", (tester) async {
      final context = await contextIn(tester, locale: const Locale("en"));

      expect(RuviaWalk.distance(context, 1240), "1.2 km");
    });
  });

  group("text", () {
    testWidgets("writes the walk's length and time on one line", (tester) async {
      final context = await contextIn(tester);

      expect(RuviaWalk.text(context, metres: 280, seconds: 202), "280 m, 4 Min. zu Fuß");
    });

    testWidgets("writes it in English in an English app", (tester) async {
      final context = await contextIn(tester, locale: const Locale("en"));

      expect(RuviaWalk.text(context, metres: 1240, seconds: 893), "1.2 km, 15 min walk");
    });
  });
}
