import "package:flutter/material.dart";
import "package:flutter_test/flutter_test.dart";
import "package:image/image.dart" as image;
import "package:ruvia_kit/config/ruvia_colors.dart";
import "package:ruvia_kit/config/theme_data.dart";
import "package:ruvia_kit/presentation/components/map/ruvia_map_area.dart";
import "package:ruvia_kit/presentation/components/map/ruvia_vehicle_badge.dart";
import "package:ruvia_kit/testing.dart";

import "../../../helpers/screen_test_harness.dart";

void main() {
  const fill = Color(0xFF1D2B4F);
  const outline = Color(0xFFF9FAFC);

  // The pixel at a logical position of a square drawn at three pixels a point.
  List<num> pixel(image.Image drawn, double x, double y) {
    final at = drawn.getPixel((x * 3).floor(), (y * 3).floor());
    return [at.r, at.g, at.b, at.a];
  }

  group("vehicleBadgePng", () {
    image.Image badge({bool pointed = false, int pixelRatio = 3}) =>
        image.decodePng(vehicleBadgePng(fill: fill, outline: outline, diameter: 26, pointed: pointed, pixelRatio: pixelRatio))!;

    test("is a square of 48 points at the pixels a point it is asked for", () {
      expect(badge().width, 144);
      expect(badge().height, 144);
      expect(badge(pixelRatio: 2).width, 96);
    });

    test("draws a disc of the diameter in the fill colour around the square's middle", () {
      final drawn = badge();

      expect(pixel(drawn, 24, 24), [0x1D, 0x2B, 0x4F, 255]);
      expect(pixel(drawn, 24 + 12.4, 24), [0x1D, 0x2B, 0x4F, 255]);
      expect(pixel(drawn, 24 - 12.4, 24), [0x1D, 0x2B, 0x4F, 255]);
      expect(pixel(drawn, 24, 24 - 12.4), [0x1D, 0x2B, 0x4F, 255]);
    });

    test("outlines the disc in the outline colour, two points wide", () {
      final drawn = badge();

      expect(pixel(drawn, 24 + 14, 24), [0xF9, 0xFA, 0xFC, 255]);
      expect(pixel(drawn, 24 - 14, 24), [0xF9, 0xFA, 0xFC, 255]);
      expect(pixel(drawn, 24, 24 - 14), [0xF9, 0xFA, 0xFC, 255]);
    });

    test("casts a soft black shadow that falls below the badge more than above it", () {
      final drawn = badge();
      final below = pixel(drawn, 24, 24 + 15.5);
      final above = pixel(drawn, 24, 24 - 15.5);

      expect(below.sublist(0, 3), [0, 0, 0]);
      expect(below[3], inInclusiveRange(40, 70));
      expect(above[3], inExclusiveRange(0, below[3]));
      expect(pixel(drawn, 24, 24 + 19)[3], 0);
    });

    test("is round without a tip, its square clear above it", () {
      final drawn = badge();

      expect(pixel(drawn, 24, 24 - 17)[3], 0);
      expect(pixel(drawn, 0.2, 0.2)[3], 0);
    });

    test("points up with a tip in the fill colour, outlined, when pointed", () {
      final drawn = badge(pointed: true);

      expect(pixel(drawn, 24, 24 - 17), [0x1D, 0x2B, 0x4F, 255]);
      expect(pixel(drawn, 24, 24 - 20.5), [0xF9, 0xFA, 0xFC, 255]);
      expect(pixel(drawn, 24, 24 - 23.5)[3], 0);
      expect(pixel(drawn, 24, 24 + 12.4), [0x1D, 0x2B, 0x4F, 255]);
      expect(pixel(drawn, 24 + 10, 24 - 15)[3], 0);
    });

    test("fills the room between the disc and the tip's sides, so the two join without a notch", () {
      final drawn = badge(pointed: true);

      // Half a point beyond the disc, 25 degrees from north: within the tip's sides.
      expect(pixel(drawn, 24 + 5.7, 24 - 12.2), [0x1D, 0x2B, 0x4F, 255]);
      expect(pixel(drawn, 24 - 5.7, 24 - 12.2), [0x1D, 0x2B, 0x4F, 255]);
      expect(pixel(badge(), 24 + 5.7, 24 - 12.2), [0xF9, 0xFA, 0xFC, 255]);
    });

    test("smooths its edges with pixels in between", () {
      final drawn = badge();
      final alphas = {for (var x = 0; x < drawn.width; x++) drawn.getPixel(x, 72).a.toInt()};

      expect(alphas.where((alpha) => alpha > 0 && alpha < 255), isNotEmpty);
    });
  });

  group("vehicleCarPng", () {
    image.Image car({int pixelRatio = 3}) => image.decodePng(vehicleCarPng(color: fill, pixelRatio: pixelRatio))!;

    // The pixel at a place of the car's grid of 24, at 0.6 points a unit, the grid's 12 and 12.5 at the square's middle.
    List<num> onGrid(image.Image drawn, double x, double y) => pixel(drawn, (x - 12) * 0.6 + 8, (y - 12.5) * 0.6 + 8);

    test("is a square of 16 points at the pixels a point it is asked for", () {
      expect(car().width, 48);
      expect(car().height, 48);
      expect(car(pixelRatio: 2).width, 32);
    });

    test("draws the car's roof, its body beside and between its lamps and its wheels in the colour", () {
      final drawn = car();

      expect(onGrid(drawn, 12, 5.75), [0x1D, 0x2B, 0x4F, 255]);
      expect(onGrid(drawn, 12, 14), [0x1D, 0x2B, 0x4F, 255]);
      expect(onGrid(drawn, 4, 12), [0x1D, 0x2B, 0x4F, 255]);
      expect(onGrid(drawn, 20, 16), [0x1D, 0x2B, 0x4F, 255]);
      expect(onGrid(drawn, 6, 19), [0x1D, 0x2B, 0x4F, 255]);
      expect(onGrid(drawn, 18, 19), [0x1D, 0x2B, 0x4F, 255]);
    });

    test("leaves its windscreen, its lamps and the gap between its wheels clear", () {
      final drawn = car();

      expect(onGrid(drawn, 12, 8.25)[3], 0);
      expect(onGrid(drawn, 6.5, 14)[3], 0);
      expect(onGrid(drawn, 17.5, 14)[3], 0);
      expect(onGrid(drawn, 12, 19)[3], 0);
    });

    test("leaves the sides of its cabin clear, narrower than its body, and the square around it", () {
      final drawn = car();

      expect(onGrid(drawn, 4.5, 7)[3], 0);
      expect(onGrid(drawn, 19.5, 7)[3], 0);
      expect(onGrid(drawn, 12, 3.8)[3], 0);
      expect(pixel(drawn, 0.2, 0.2)[3], 0);
      expect(pixel(drawn, 1.5, 8)[3], 0);
      expect(pixel(drawn, 14.5, 8)[3], 0);
      expect(pixel(drawn, 8, 0.4)[3], 0);
      expect(pixel(drawn, 8, 15.6)[3], 0);
    });
  });

  group("vehicleBadgeColors", () {
    for (final (mode, colors) in [("light", RuviaColors.light), ("dark", RuviaColors.dark)]) {
      test("gives a vehicle on plan primary, a ride's vehicle and one that deviates gold, one in trouble the error colour in the $mode theme", () {
        expect(vehicleBadgeColors(RuviaMapMarkerType.vehicleCalm, colors), (fill: colors.primary, car: colors.onPrimary));
        expect(vehicleBadgeColors(RuviaMapMarkerType.vehicle, colors), (fill: colors.gold, car: colors.navy));
        expect(vehicleBadgeColors(RuviaMapMarkerType.vehicleWarning, colors), (fill: colors.gold, car: colors.navy));
        expect(vehicleBadgeColors(RuviaMapMarkerType.vehicleAlert, colors), (fill: colors.error, car: colors.onPrimary));
      });
    }
  });

  group("RuviaVehicleBadge", () {
    for (final (mode, theme, colors) in [("light", themeData, RuviaColors.light), ("dark", darkThemeData, RuviaColors.dark)]) {
      testWidgets("is a disc of its size in its type's fill, ringed in the surface colour, with the map's car in its type's colour in the $mode theme", (
        tester,
      ) async {
        await pumpComponent(tester, const RuviaVehicleBadge(type: RuviaMapMarkerType.vehicleAlert, size: 20), theme: theme);

        expect(tester.getSize(find.byType(RuviaVehicleBadge)), const Size(20, 20));
        final disc = tester.widget<Container>(find.byType(Container)).decoration! as BoxDecoration;
        expect(disc.color, colors.error);
        expect(disc.shape, BoxShape.circle);
        expect(disc.boxShadow, [BoxShadow(color: colors.surface, spreadRadius: 2)]);
        final car = find.descendant(of: find.byType(RuviaVehicleBadge), matching: find.byType(CustomPaint));
        expect(tester.getSize(car), const Size(12, 12));
        expect(car, paints..path(color: colors.onPrimary));
      });
    }

    testWidgets("draws its car as the map does, in its middle: windscreen and lamps cut out of a cabin on a wider body, the wheels below it", (tester) async {
      await pumpComponent(tester, const RuviaVehicleBadge(type: RuviaMapMarkerType.vehicleCalm, size: 40));

      final car = find.descendant(of: find.byType(RuviaVehicleBadge), matching: find.byType(CustomPaint));
      expect(tester.getSize(car), const Size(24, 24));
      // A place of the car's grid of 24 on its square of 24, the grid's 12 and 12.5 at the square's middle.
      Offset at(double x, double y) => Offset(x, y - 0.5);
      expect(
        car,
        paints
          ..path(
            includes: [at(12, 5.75), at(12, 14), at(4, 12), at(20, 16)],
            excludes: [at(12, 8.25), at(6.5, 14), at(17.5, 14), at(4.5, 7), at(19.5, 7), at(12, 3.8), at(1.5, 14)],
          )
          ..path(includes: [at(6, 19), at(18, 19)], excludes: [at(12, 19), at(6, 20.8)]),
      );
    });

    testWidgets("passes the accessibility checks in light and dark, and with text at 200 %", (tester) async {
      await expectAccessibleInEveryMode(
        tester,
        (theme) => pumpComponent(
          tester,
          Row(children: [for (final type in RuviaMapMarkerType.values) RuviaVehicleBadge(type: type, size: 16)]),
          theme: theme,
        ),
      );
    });
  });
}
