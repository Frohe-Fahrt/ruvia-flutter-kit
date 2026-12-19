import "package:flutter/material.dart";
import "package:flutter_test/flutter_test.dart";
import "package:ruvia_kit/ruvia_kit.dart";

void main() {
  // The test font draws each glyph as wide as its size: a word of 10 letters at 10 is 100 wide.
  const style = TextStyle(fontSize: 10, height: 1);
  const leadingKey = Key("leading");
  const trailingKey = Key("trailing");

  Future<void> pump(
    WidgetTester tester, {
    required String text,
    double width = 300,
    Size trailing = const Size(100, 40),
    String? trailingText,
    double spacing = 8,
    CrossAxisAlignment belowAlignment = CrossAxisAlignment.start,
    TextDirection textDirection = TextDirection.ltr,
    bool unbounded = false,
  }) async {
    final besideOrBelow = RuviaBesideOrBelow(
      key: const Key("besideOrBelow"),
      spacing: spacing,
      belowAlignment: belowAlignment,
      leading: Text(text, key: leadingKey, style: style),
      trailing: trailingText == null
          ? SizedBox(key: trailingKey, width: trailing.width, height: trailing.height)
          : Text(trailingText, key: trailingKey, style: style),
    );

    await tester.pumpWidget(
      Directionality(
        textDirection: textDirection,
        child: Align(
          alignment: Alignment.topLeft,
          child: unbounded ? UnconstrainedBox(alignment: Alignment.topLeft, child: besideOrBelow) : SizedBox(width: width, child: besideOrBelow),
        ),
      ),
    );
  }

  Rect rectOf(WidgetTester tester, Key key) => tester.getRect(find.byKey(key));

  group("side by side", () {
    testWidgets("puts the trailing child at the end, as wide as it needs, and the leading one across the rest", (tester) async {
      await pump(tester, text: "a line of short words");

      expect(rectOf(tester, trailingKey), const Rect.fromLTWH(200, 0, 100, 40));
      expect(rectOf(tester, leadingKey).left, 0);
      expect(rectOf(tester, leadingKey).width, 192);
    });

    testWidgets("wraps a long leading text beside the trailing child while every word fits there", (tester) async {
      await pump(tester, text: "many short words that need more than one line here");

      expect(rectOf(tester, leadingKey).width, 192);
      expect(rectOf(tester, leadingKey).height, greaterThan(10));
      expect(rectOf(tester, trailingKey).left, 200);
    });

    testWidgets("centres the two on each other", (tester) async {
      await pump(tester, text: "one line");

      expect(rectOf(tester, leadingKey).top, 15);
      expect(rectOf(tester, trailingKey).top, 0);
      expect(tester.getSize(find.byKey(const Key("besideOrBelow"))), const Size(300, 40));

      await pump(tester, text: "one line", trailing: const Size(100, 4));

      expect(rectOf(tester, leadingKey).top, 0);
      expect(rectOf(tester, trailingKey).top, 3);
      expect(tester.getSize(find.byKey(const Key("besideOrBelow"))), const Size(300, 10));
    });

    testWidgets("measures the trailing child at its whole width, not at its widest word", (tester) async {
      // The leading word of 150 fits beside the trailing word of 100, not beside its two words of 210.
      await pump(tester, text: "w" * 15, trailingText: "${"w" * 10} ${"w" * 10}");

      expect(rectOf(tester, trailingKey).top, greaterThan(0));
      expect(rectOf(tester, trailingKey).left, 0);
    });

    testWidgets("lays the leading child out at no width when the trailing one fills the width to a rounding error", (tester) async {
      await tester.pumpWidget(
        Directionality(
          textDirection: TextDirection.ltr,
          child: Align(
            alignment: Alignment.topLeft,
            child: SizedBox(
              width: 108 - 1e-11,
              child: RuviaBesideOrBelow(
                spacing: 8,
                leading: const SizedBox.shrink(key: leadingKey),
                trailing: const SizedBox(key: trailingKey, width: 100, height: 40),
              ),
            ),
          ),
        ),
      );

      expect(tester.takeException(), isNull);
      expect(rectOf(tester, leadingKey).width, 0);
    });

    testWidgets("keeps the two side by side when the widest word fits exactly", (tester) async {
      // The word of 190, the gap of 8 and the trailing child's 100 make the 298.
      await pump(tester, text: "a ${"w" * 19}", width: 298);

      expect(rectOf(tester, trailingKey).left, 198);
      expect(rectOf(tester, trailingKey).top, 0);
    });

    testWidgets("puts the trailing child at the left in a right-to-left text", (tester) async {
      await pump(tester, text: "one line", textDirection: TextDirection.rtl);

      expect(rectOf(tester, trailingKey).left, 0);
      expect(rectOf(tester, leadingKey).left, 108);
    });

    testWidgets("sits side by side without a bounded width, each as wide as it needs", (tester) async {
      await pump(tester, text: "one line", unbounded: true);

      expect(rectOf(tester, leadingKey), const Rect.fromLTWH(0, 15, 80, 10));
      expect(rectOf(tester, trailingKey), const Rect.fromLTWH(88, 0, 100, 40));
    });
  });

  group("below", () {
    testWidgets("puts the trailing child below once a word of the leading one does not fit beside it", (tester) async {
      await pump(tester, text: "a ${"w" * 19}", width: 297);

      expect(rectOf(tester, leadingKey).width, 297);
      expect(rectOf(tester, trailingKey), Rect.fromLTWH(0, rectOf(tester, leadingKey).bottom + 8, 100, 40));
      expect(tester.getSize(find.byKey(const Key("besideOrBelow"))).height, rectOf(tester, leadingKey).height + 8 + 40);
    });

    testWidgets("puts the trailing child at the end when asked", (tester) async {
      await pump(tester, text: "w" * 25, belowAlignment: CrossAxisAlignment.end);

      expect(rectOf(tester, trailingKey).left, 200);
    });

    testWidgets("puts the trailing child at the start of a right-to-left text", (tester) async {
      await pump(tester, text: "w" * 25, textDirection: TextDirection.rtl);

      expect(rectOf(tester, trailingKey).left, 200);
    });

    testWidgets("centres the trailing child when asked", (tester) async {
      await pump(tester, text: "w" * 25, belowAlignment: CrossAxisAlignment.center);

      expect(rectOf(tester, trailingKey).left, 100);
    });

    testWidgets("spans the trailing child across the width when stretched", (tester) async {
      await pump(tester, text: "w" * 25, belowAlignment: CrossAxisAlignment.stretch);

      expect(rectOf(tester, trailingKey).width, 300);
    });

    testWidgets("keeps a trailing child wider than the width inside it", (tester) async {
      await pump(tester, text: "w" * 25, trailing: const Size(400, 40));

      expect(rectOf(tester, trailingKey).width, 300);
    });
  });

  group("drawing", () {
    testWidgets("draws both children and hands a tap to the one under it", (tester) async {
      var taps = 0;
      await tester.pumpWidget(
        Directionality(
          textDirection: TextDirection.ltr,
          child: Align(
            alignment: Alignment.topLeft,
            child: SizedBox(
              width: 300,
              child: RuviaBesideOrBelow(
                key: const Key("besideOrBelow"),
                leading: const ColoredBox(key: leadingKey, color: Color(0xFF00FF00), child: SizedBox(height: 40)),
                trailing: GestureDetector(
                  onTap: () => taps++,
                  child: const ColoredBox(key: trailingKey, color: Color(0xFFFF0000), child: SizedBox(width: 100, height: 40)),
                ),
              ),
            ),
          ),
        ),
      );

      expect(
        tester.renderObject(find.byKey(const Key("besideOrBelow"))),
        paints
          ..rect(color: const Color(0xFF00FF00))
          ..rect(color: const Color(0xFFFF0000)),
      );

      await tester.tap(find.byKey(trailingKey));

      expect(taps, 1);
    });

    testWidgets("lays itself out again when its gap, its alignment below or the text direction change", (tester) async {
      await pump(tester, text: "w" * 25);
      expect(rectOf(tester, trailingKey).topLeft, Offset(0, rectOf(tester, leadingKey).bottom + 8));

      await pump(tester, text: "w" * 25, spacing: 16);
      expect(rectOf(tester, trailingKey).topLeft, Offset(0, rectOf(tester, leadingKey).bottom + 16));

      await pump(tester, text: "w" * 25, spacing: 16, belowAlignment: CrossAxisAlignment.end);
      expect(rectOf(tester, trailingKey).left, 200);

      await pump(tester, text: "w" * 25, spacing: 16, belowAlignment: CrossAxisAlignment.end, textDirection: TextDirection.rtl);
      expect(rectOf(tester, trailingKey).left, 0);
    });

    testWidgets("lays itself out again when only the text direction changes", (tester) async {
      Future<void> pumpIn(TextDirection textDirection) => tester.pumpWidget(
        Directionality(
          textDirection: textDirection,
          child: Align(
            alignment: Alignment.topLeft,
            child: SizedBox(
              width: 300,
              child: RuviaBesideOrBelow(
                leading: const SizedBox(key: leadingKey, height: 10),
                trailing: const SizedBox(key: trailingKey, width: 100, height: 40),
              ),
            ),
          ),
        ),
      );

      await pumpIn(TextDirection.ltr);
      expect(rectOf(tester, trailingKey).left, 200);

      await pumpIn(TextDirection.rtl);
      expect(rectOf(tester, trailingKey).left, 0);
    });

    test("refuses to place the trailing child below by a baseline", () {
      expect(
        () => RuviaBesideOrBelow(leading: const SizedBox(), trailing: const SizedBox(), belowAlignment: CrossAxisAlignment.baseline),
        throwsAssertionError,
      );
    });
  });

  group("intrinsic sizes", () {
    testWidgets("is at least as wide as the widest word or the trailing child, and at most both side by side", (tester) async {
      await pump(tester, text: "a ${"w" * 12} line");
      final box = tester.renderObject<RenderBox>(find.byKey(const Key("besideOrBelow")));

      expect(box.getMinIntrinsicWidth(double.infinity), 120);
      expect(box.getMaxIntrinsicWidth(double.infinity), 190 + 8 + 100);
    });

    testWidgets("is as high as it lays itself out, side by side or below", (tester) async {
      await pump(tester, text: "w" * 25);
      final box = tester.renderObject<RenderBox>(find.byKey(const Key("besideOrBelow")));

      expect(box.getMinIntrinsicHeight(300), box.size.height);
      expect(box.getMaxIntrinsicHeight(300), box.size.height);
      expect(box.getMinIntrinsicHeight(1000), 40);
      expect(box.getMaxIntrinsicHeight(1000), 40);
    });

    testWidgets("measures a size it is not laid out at without laying out its children", (tester) async {
      await pump(tester, text: "w" * 25);
      final box = tester.renderObject<RenderBox>(find.byKey(const Key("besideOrBelow")));
      final leading = rectOf(tester, leadingKey);

      expect(box.getDryLayout(const BoxConstraints(maxWidth: 1000)), const Size(1000, 40));
      expect(box.getDryLayout(const BoxConstraints(maxWidth: 300)), box.size);
      expect(rectOf(tester, leadingKey), leading);

      await pump(tester, text: "w" * 25, width: 1000);
      final trailing = rectOf(tester, trailingKey);

      // A width not measured before: the box keeps each dry size it measured.
      expect(box.getDryLayout(const BoxConstraints(maxWidth: 299)).height, greaterThan(40));
      expect(rectOf(tester, trailingKey), trailing);
    });
  });
}
