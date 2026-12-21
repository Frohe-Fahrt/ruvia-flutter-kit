import "package:flutter/material.dart";
import "package:flutter/semantics.dart";
import "package:flutter_test/flutter_test.dart";
import "package:ruvia_kit/ruvia_kit.dart";
import "package:ruvia_kit/testing.dart";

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

    testWidgets("hides what is typed, offers no suggestions, and shows the suffix", (tester) async {
      await pumpComponent(
        tester,
        SizedBox(
          width: 320,
          child: RuviaField(
            label: "Passwort",
            controller: controller,
            obscureText: true,
            suffixIcon: const Icon(Icons.visibility_outlined, key: Key("suffix")),
          ),
        ),
      );

      final field = tester.widget<TextField>(find.byType(TextField));
      expect(field.obscureText, isTrue);
      expect(field.enableSuggestions, isFalse);
      expect(find.byKey(const Key("suffix")), findsOneWidget);
      expect(tester.getSize(find.byType(TextField)).height, 48);
    });

    testWidgets("shows a spinner at its end while loading, in place of the suffix, named for a screen reader", (tester) async {
      final semantics = tester.ensureSemantics();
      await pumpComponent(
        tester,
        SizedBox(
          width: 320,
          child: RuviaField(
            label: "Fahrgast suchen",
            controller: controller,
            icon: Icons.search,
            loading: true,
            suffixIcon: const Icon(Icons.close, key: Key("suffix")),
          ),
        ),
      );

      final spinner = find.descendant(of: find.byType(TextField), matching: find.byType(RuviaFieldSpinner));
      expect(spinner, findsOneWidget);
      expect(find.byKey(const Key("suffix")), findsNothing);
      expect(tester.getSize(find.descendant(of: spinner, matching: find.byType(CircularProgressIndicator))), const Size(16, 16));
      expect(tester.getCenter(spinner).dy, tester.getCenter(find.byType(TextField)).dy);
      expect(tester.getTopRight(spinner).dx, greaterThan(tester.getCenter(find.byType(TextField)).dx));
      expect(tester.getSize(find.byType(TextField)).height, 48);
      expect(find.bySemanticsLabel("Lädt …"), findsOneWidget);
      semantics.dispose();
    });

    testWidgets("shows its suffix and no spinner while not loading", (tester) async {
      await pumpComponent(
        tester,
        SizedBox(
          width: 320,
          child: RuviaField(
            label: "Fahrgast suchen",
            controller: controller,
            suffixIcon: const Icon(Icons.close, key: Key("suffix")),
          ),
        ),
      );

      expect(find.byType(RuviaFieldSpinner), findsNothing);
      expect(find.byKey(const Key("suffix")), findsOneWidget);
    });

    testWidgets("shows what is typed by default", (tester) async {
      await pumpComponent(
        tester,
        SizedBox(
          width: 320,
          child: RuviaField(label: "Benutzername", controller: controller),
        ),
      );

      final field = tester.widget<TextField>(find.byType(TextField));
      expect(field.obscureText, isFalse);
      expect(field.enableSuggestions, isTrue);
    });

    testWidgets("is as high as its lines, with a keyboard for lines, and scrolls past its most lines", (tester) async {
      await pumpComponent(
        tester,
        SizedBox(
          width: 320,
          child: RuviaField(label: "Text", controller: controller, minLines: 4, maxLines: 6),
        ),
      );
      final oneLine = tester.getSize(find.byType(TextField)).height;

      final field = tester.widget<TextField>(find.byType(TextField));
      expect(field.keyboardType, TextInputType.multiline);
      expect(oneLine, greaterThan(48 + 3 * 20));

      await tester.enterText(find.byType(TextField), List.generate(12, (index) => "Absatz $index").join("\n"));
      await tester.pump();
      final full = tester.getSize(find.byType(TextField)).height;
      expect(full, greaterThan(oneLine));
      expect(full, lessThan(oneLine * 6 / 4 + 8));
    });

    testWidgets("is one line by default", (tester) async {
      await pumpComponent(
        tester,
        SizedBox(
          width: 320,
          child: RuviaField(label: "E-Mail", controller: controller, keyboardType: TextInputType.emailAddress),
        ),
      );

      final field = tester.widget<TextField>(find.byType(TextField));
      expect(field.maxLines, 1);
      expect(field.keyboardType, TextInputType.emailAddress);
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

    testWidgets("wraps a hint that no longer fits its one line, as with text at 200 % on a phone, and grows with it", (tester) async {
      await useRuviaFonts(tester);
      useLargeText(tester);
      await pumpComponent(
        tester,
        SizedBox(
          width: 200,
          child: RuviaField(label: "E-Mail", controller: controller, hintText: "name@beispiel.de"),
        ),
      );

      expect(tester.getSize(find.byType(TextField)).height, greaterThan(RuviaSize.control));
      expectTextWhole(tester, find.byType(RuviaField));
    });

    testWidgets("keeps a hint that fits on the box's one line, 48 high", (tester) async {
      await pumpComponent(
        tester,
        SizedBox(
          width: 320,
          child: RuviaField(label: "E-Mail", controller: controller, hintText: "name@beispiel.de"),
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
      final box = find.byType(TextField);
      expect(error, findsOneWidget);
      expect(tester.widget<Text>(error).style!.color, RuviaColors.light.errorText);
      expect(tester.getTopLeft(error).dx, tester.getTopLeft(box).dx, reason: "flush left, like the label");
      expect(tester.getTopLeft(error).dy, tester.getBottomLeft(box).dy + 4);
      expect(tester.getSize(box).height, 48, reason: "the error adds no room inside the box");
    });

    testWidgets("lets a screen reader read out its error as it appears", (tester) async {
      final semantics = tester.ensureSemantics();
      await pumpComponent(
        tester,
        SizedBox(
          width: 320,
          child: RuviaField(label: "Code", controller: controller, errorText: "Dieser Code passt nicht."),
        ),
      );

      final field = tester.getSemantics(find.byType(TextField));
      expect(field, isSemantics(label: "Code\nDieser Code passt nicht.", isTextField: true, isLiveRegion: true));
      expect(field.getSemanticsData().validationResult, SemanticsValidationResult.invalid);
      semantics.dispose();
    });

    testWidgets("tells a screen reader it is valid without an error", (tester) async {
      final semantics = tester.ensureSemantics();
      await pumpComponent(
        tester,
        SizedBox(
          width: 320,
          child: RuviaField(label: "Code", controller: controller),
        ),
      );

      expect(tester.getSemantics(find.byType(TextField)).getSemanticsData().validationResult, isNot(SemanticsValidationResult.invalid));
      semantics.dispose();
    });

    testWidgets("turns its border red with an error", (tester) async {
      await pumpComponent(
        tester,
        SizedBox(
          width: 320,
          child: RuviaField(label: "Code", controller: controller, errorText: "Dieser Code passt nicht."),
        ),
      );

      final decorator = tester.widget<InputDecorator>(find.byType(InputDecorator));
      expect(decorator.decoration.error, isNotNull);
    });

    testWidgets("shows its helper below the field in ink-muted", (tester) async {
      await pumpComponent(
        tester,
        SizedBox(
          width: 320,
          child: RuviaField(label: "Code", controller: controller, helperText: "Wir haben Ihnen einen neuen Code geschickt."),
        ),
      );

      expect(tester.widget<Text>(find.text("Wir haben Ihnen einen neuen Code geschickt.")).style!.color, RuviaColors.light.inkMuted);
      expect(tester.widget<InputDecorator>(find.byType(InputDecorator)).decoration.error, isNull);
    });

    testWidgets("shows the validator's error on validate, and hides it once the input is valid", (tester) async {
      final formKey = GlobalKey<FormState>();
      await pumpComponent(
        tester,
        SizedBox(
          width: 320,
          child: Form(
            key: formKey,
            child: RuviaField(label: "Code", controller: controller, validator: (code) => code!.length == 6 ? null : "Sechs Ziffern"),
          ),
        ),
      );

      await tester.enterText(find.byType(TextField), "123");
      expect(formKey.currentState!.validate(), isFalse);
      await tester.pump();
      expect(find.text("Sechs Ziffern"), findsOneWidget);

      await tester.enterText(find.byType(TextField), "123456");
      await tester.pump();
      expect(find.text("Sechs Ziffern"), findsNothing);
    });

    testWidgets("validates what the controller holds, also after it was cleared", (tester) async {
      final formKey = GlobalKey<FormState>();
      await pumpComponent(
        tester,
        SizedBox(
          width: 320,
          child: Form(
            key: formKey,
            child: RuviaField(label: "Code", controller: controller, validator: (code) => code!.isEmpty ? "Leer" : null),
          ),
        ),
      );

      await tester.enterText(find.byType(TextField), "123");
      controller.clear();

      expect(formKey.currentState!.validate(), isFalse);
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

  group("accessibility", () {
    testWidgets("passes the accessibility checks in light and dark, and with text at 200 %", (tester) async {
      final controller = TextEditingController(text: "mia@");
      addTearDown(controller.dispose);

      await expectAccessibleInEveryMode(
        tester,
        (theme) => pumpComponent(
          tester,
          SizedBox(
            width: 320,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                RuviaField(label: "E-Mail", controller: controller, helperText: "Wir senden dir einen Code.", hintText: "name@beispiel.de"),
                RuviaField(label: "Telefon", controller: TextEditingController(), errorText: "Bitte eine Nummer eingeben"),
                RuviaField(label: "Kennung", controller: TextEditingController(), enabled: false),
              ],
            ),
          ),
          theme: theme,
        ),
      );
    });

    testWidgets("passes them while it loads", (tester) async {
      final controller = TextEditingController(text: "Lindenstr");
      addTearDown(controller.dispose);

      await expectAccessibleInEveryMode(
        tester,
        (theme) => pumpComponent(
          tester,
          SizedBox(
            width: 320,
            child: RuviaField(label: "Ort", controller: controller, loading: true),
          ),
          theme: theme,
        ),
      );
    });
  });
}
