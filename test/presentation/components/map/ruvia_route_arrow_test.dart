import "dart:ui";

import "package:flutter_test/flutter_test.dart";
import "package:image/image.dart" as image;
import "package:ruvia_kit/presentation/components/map/ruvia_route_arrow.dart";

void main() {
  group("routeArrowPng", () {
    const fill = Color(0xFF1D2B4F);
    const outline = Color(0xFFF9FAFC);

    image.Image arrow({int pixelRatio = 3}) => image.decodePng(routeArrowPng(fill: fill, outline: outline, pixelRatio: pixelRatio))!;

    // The pixel at a logical position of the 18-point square, at three pixels a point.
    List<num> pixel(image.Image arrow, double x, double y) {
      final at = arrow.getPixel((x * 3).floor(), (y * 3).floor());
      return [at.r, at.g, at.b, at.a];
    }

    test("is a square of 18 points at the pixels a point it is asked for", () {
      expect(arrow().width, 54);
      expect(arrow().height, 54);
      expect(arrow(pixelRatio: 2).width, 36);
    });

    test("draws the chevron in the fill colour, from its arms to its tip on the right", () {
      final drawn = arrow();

      expect(pixel(drawn, 11.6, 9), [0x1D, 0x2B, 0x4F, 255]);
      expect(pixel(drawn, 6.4, 3.6), [0x1D, 0x2B, 0x4F, 255]);
      expect(pixel(drawn, 6.4, 14.4), [0x1D, 0x2B, 0x4F, 255]);
    });

    test("outlines the chevron in the outline colour", () {
      final drawn = arrow();

      expect(pixel(drawn, 13.9, 9), [0xF9, 0xFA, 0xFC, 255]);
      expect(pixel(drawn, 4.4, 3.6), [0xF9, 0xFA, 0xFC, 255]);
      expect(pixel(drawn, 4.4, 14.4), [0xF9, 0xFA, 0xFC, 255]);
    });

    test("leaves the square around the chevron and the mouth behind its tip clear", () {
      final drawn = arrow();

      expect(pixel(drawn, 0.2, 0.2)[3], 0);
      expect(pixel(drawn, 17.8, 9)[3], 0);
      expect(pixel(drawn, 12, 1)[3], 0);
      expect(pixel(drawn, 12, 17)[3], 0);
      expect(pixel(drawn, 4.8, 9)[3], 0);
    });

    test("smooths its edges with pixels in between", () {
      final drawn = arrow();
      final alphas = {for (var x = 0; x < drawn.width; x++) drawn.getPixel(x, 27).a.toInt()};

      expect(alphas.where((alpha) => alpha > 0 && alpha < 255), isNotEmpty);
    });
  });
}
