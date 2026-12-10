import "package:flutter/material.dart";
import "package:flutter_test/flutter_test.dart";
import "package:ruvia_kit/ruvia_kit.dart";

import "../../helpers/screen_test_harness.dart";

void main() {
  late TextEditingController controller;

  setUp(() => controller = TextEditingController());
  tearDown(() => controller.dispose());

  group("RuviaField", () {
    testWidgets("shows its label above the field, in caption and ink-muted", (tester) async {
      await pumpComponent(
        tester,
        SizedBox(
          width: 320,
          child: RuviaField(label: "E-Mail-Adresse", controller: controller),
        ),
      );

      final label = find.text("E-Mail-Adresse");
      expect(tester.getBottomLeft(label).dy, lessThanOrEqualTo(tester.getTopLeft(find.byType(TextField)).dy));
      expect(tester.widget<Text>(label).style!.color, RuviaColors.light.inkMuted);
      expect(tester.widget<Text>(label).style!.fontSize, 12);
    });

    testWidgets("is 48 high", (tester) async {
      await pumpComponent(
        tester,
        SizedBox(
          width: 320,
          child: RuviaField(label: "E-Mail-Adresse", controller: controller),
        ),
      );

      expect(tester.getSize(find.byType(TextField)).height, 48);
    });

    testWidgets("names the field by its label for screen readers", (tester) async {
      final semantics = tester.ensureSemantics();
      await pumpComponent(
        tester,
        SizedBox(
          width: 320,
          child: RuviaField(label: "E-Mail-Adresse", controller: controller),
        ),
      );

      expect(find.bySemanticsLabel("E-Mail-Adresse"), findsOneWidget);
      semantics.dispose();
    });

    testWidgets("shows an error below the field in error-text", (tester) async {
      await pumpComponent(
        tester,
        SizedBox(
          width: 320,
          child: RuviaField(label: "Code", controller: controller, errorText: "Dieser Code passt nicht."),
        ),
      );

      final error = find.text("Dieser Code passt nicht.");
      expect(error, findsOneWidget);
      expect(tester.widget<Text>(error).style!.color, RuviaColors.light.errorText);
      expect(tester.getTopLeft(error).dy, greaterThan(tester.getBottomLeft(find.byType(EditableText)).dy));
    });

    testWidgets("reports what is typed", (tester) async {
      final typed = <String>[];
      await pumpComponent(
        tester,
        SizedBox(
          width: 320,
          child: RuviaField(label: "Code", controller: controller, onChanged: typed.add),
        ),
      );

      await tester.enterText(find.byType(TextField), "123");

      expect(typed, ["123"]);
      expect(controller.text, "123");
    });

    testWidgets("shows its icon in ink-muted at 20", (tester) async {
      await pumpComponent(
        tester,
        SizedBox(
          width: 320,
          child: RuviaField(label: "Adresse", controller: controller, icon: Icons.search),
        ),
      );

      expect(tester.widget<Icon>(find.byIcon(Icons.search)).size, 20);
      final iconColor = IconTheme.of(tester.element(find.byIcon(Icons.search))).color;
      expect(iconColor, RuviaColors.light.inkMuted);
    });
  });
}
