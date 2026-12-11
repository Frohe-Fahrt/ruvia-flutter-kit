import "package:flutter/material.dart";
import "package:flutter/rendering.dart";
import "package:flutter_test/flutter_test.dart";
import "package:ruvia_kit/ruvia_kit.dart";

void main() {
  // The test font draws every character 16 px wide: the 320 px box holds 20 of them.
  Future<RenderParagraph> layOut(WidgetTester tester, String text) async {
    await tester.pumpWidget(
      Directionality(
        textDirection: TextDirection.ltr,
        child: Center(
          child: SizedBox(
            width: 320,
            child: Text(text, key: const Key("text"), style: const TextStyle(fontSize: 16)),
          ),
        ),
      ),
    );
    return tester.renderObject<RenderParagraph>(find.descendant(of: find.byKey(const Key("text")), matching: find.byType(RichText)));
  }

  TextBox boxOf(RenderParagraph paragraph, int offset) => paragraph.getBoxesForSelection(TextSelection(baseOffset: offset, extentOffset: offset + 1)).single;

  testWidgets("breaks an email that does not fit before its @, not after a hyphen", (tester) async {
    // Without the helper the line would end at "anna-": the hyphen is a break point too.
    final text = "Code an ${emailBreakingOnlyBeforeAt("anna-lena.kroeger@mail.de")}";
    final paragraph = await layOut(tester, text);

    final hyphen = boxOf(paragraph, text.indexOf("-"));
    final at = boxOf(paragraph, text.indexOf("@"));
    expect(boxOf(paragraph, text.indexOf("-") + 1).top, hyphen.top);
    expect(at.top, greaterThan(hyphen.top));
    expect(at.left, lessThan(1));
  });

  testWidgets("leaves an email that fits on one line", (tester) async {
    final text = emailBreakingOnlyBeforeAt("jo-an@ab.de");
    final paragraph = await layOut(tester, text);

    expect(boxOf(paragraph, text.indexOf("@")).top, boxOf(paragraph, 0).top);
  });

  test("adds only invisible characters", () {
    expect(emailBreakingOnlyBeforeAt("anna-lena@mail-elbhausen.de").replaceAll(RegExp("[\u200B\u2060]"), ""), "anna-lena@mail-elbhausen.de");
  });
}
