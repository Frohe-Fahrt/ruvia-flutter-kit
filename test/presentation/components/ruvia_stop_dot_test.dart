import "package:flutter/material.dart";
import "package:flutter_test/flutter_test.dart";
import "package:ruvia_kit/ruvia_kit.dart";
import "package:ruvia_kit/presentation/components/map/ruvia_vehicle_badge.dart";
import "package:ruvia_kit/testing.dart";

import "../../helpers/screen_test_harness.dart";

void main() {
  group("RuviaStopDot", () {
    BoxDecoration decorationOf(WidgetTester tester, Finder finder) => tester.widget<Container>(finder).decoration! as BoxDecoration;

    for (final (mode, theme, colors) in [("light", themeData, RuviaColors.light), ("dark", darkThemeData, RuviaColors.dark)]) {
      testWidgets("is a green dot where passengers board in the $mode theme", (tester) async {
        await pumpComponent(tester, const RuviaStopDot(type: RuviaMapMarkerType.pickUp), theme: theme);

        expect(tester.getSize(find.byType(RuviaStopDot)), const Size(RuviaSize.stop, RuviaSize.stop));
        expect(find.byType(Container), findsOneWidget);
        final dot = decorationOf(tester, find.byType(Container));
        expect(dot.color, colors.green);
        expect(dot.shape, BoxShape.circle);
        expect(dot.boxShadow, [BoxShadow(color: colors.surface, spreadRadius: 3)]);
      });

      testWidgets("is an ink dot with a light centre where they alight in the $mode theme", (tester) async {
        await pumpComponent(tester, const RuviaStopDot(type: RuviaMapMarkerType.dropOff), theme: theme);

        expect(tester.getSize(find.byType(RuviaStopDot)), const Size(RuviaSize.stop, RuviaSize.stop));
        expect(decorationOf(tester, find.byType(Container).first).color, colors.ink);
        expect(decorationOf(tester, find.byType(Container).last).color, colors.surface);
        expect(tester.getSize(find.byType(Container).last), const Size(6, 6));
      });

      testWidgets("is the vehicle's dot for the vehicle in the $mode theme", (tester) async {
        await pumpComponent(tester, const RuviaStopDot(type: RuviaMapMarkerType.vehicle), theme: theme);

        expect(find.byType(RuviaVehicleDot), findsOneWidget);
        expect(decorationOf(tester, find.byType(Container).first).color, colors.gold);
      });

      testWidgets("is a small badge in primary for a vehicle that runs as planned in the $mode theme", (tester) async {
        await pumpComponent(tester, const RuviaStopDot(type: RuviaMapMarkerType.vehicleCalm), theme: theme);

        expect(tester.getSize(find.byType(RuviaStopDot)), const Size(16, 16));
        final badge = tester.widget<RuviaVehicleBadge>(find.byType(RuviaVehicleBadge));
        expect(badge.type, RuviaMapMarkerType.vehicleCalm);
        expect(badge.size, 16);
        expect(decorationOf(tester, find.byType(Container)).color, colors.primary);
      });

      for (final (name, type, color) in [("gold", RuviaMapMarkerType.vehicleWarning, colors.gold), ("error", RuviaMapMarkerType.vehicleAlert, colors.error)]) {
        testWidgets("is a vehicle's badge in $name on a halo of it for ${type.name} in the $mode theme", (tester) async {
          await pumpComponent(tester, RuviaStopDot(type: type), theme: theme);

          expect(tester.getSize(find.byType(RuviaStopDot)), const Size(28, 28));
          final halo = decorationOf(tester, find.byType(Container).first);
          expect(halo.color, color.withValues(alpha: 0.28));
          expect(halo.shape, BoxShape.circle);
          final badge = tester.widget<RuviaVehicleBadge>(find.byType(RuviaVehicleBadge));
          expect(badge.type, type);
          expect(tester.getSize(find.byType(RuviaVehicleBadge)), const Size(RuviaSize.vehicle, RuviaSize.vehicle));
          expect(decorationOf(tester, find.byType(Container).last).color, color);
        });
      }

      testWidgets("is a stop place's sign for a stop place in the $mode theme", (tester) async {
        await pumpComponent(tester, const RuviaStopDot(type: RuviaMapMarkerType.stopPlace), theme: theme);

        expect(tester.widget<RuviaStopPlaceSign>(find.byType(RuviaStopPlaceSign)).kind, StopPlaceKind.stop);
      });

      testWidgets("is a virtual stop's sign for a virtual stop place in the $mode theme", (tester) async {
        await pumpComponent(tester, const RuviaStopDot(type: RuviaMapMarkerType.virtualStopPlace), theme: theme);

        expect(tester.widget<RuviaStopPlaceSign>(find.byType(RuviaStopPlaceSign)).kind, StopPlaceKind.virtualStop);
      });
    }
  });

  group("accessibility", () {
    testWidgets("passes the accessibility checks in light and dark, and with text at 200 %", (tester) async {
      await expectAccessibleInEveryMode(
        tester,
        (theme) => pumpComponent(
          tester,
          Row(children: [for (final type in RuviaMapMarkerType.values) RuviaStopDot(type: type)]),
          theme: theme,
        ),
      );
    });
  });
}
