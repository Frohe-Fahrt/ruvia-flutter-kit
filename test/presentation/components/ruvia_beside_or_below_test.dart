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
    CrossAxisAlignment belowAlignment = CrossAxisAlignment.start,
    TextDirection textDirection = TextDirection.ltr,
    bool unbounded = false,
  }) async {
    final besideOrBelow = RuviaBesideOrBelow(
      key: const Key("besideOrBelow"),
      spacing: 8,
      belowAlignment: belowAlignment,
      leading: Text(text, key: leadingKey, style: style),
      trailing: SizedBox(key: trailingKey, width: trailing.width, height: trailing.height),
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
      expect(box.getMaxIntrinsicHeight(1000), 40);
    });
  });
}
