import "package:flutter/material.dart";
import "package:flutter/semantics.dart";
import "package:flutter_test/flutter_test.dart";
import "package:ruvia_kit/ruvia_kit.dart";
import "package:ruvia_kit/testing.dart";

import "../../helpers/screen_test_harness.dart";

void main() {
  group("RuviaAnnouncementBanner", () {
    for (final (mode, theme, colors) in [("light", themeData, RuviaColors.light), ("dark", darkThemeData, RuviaColors.dark)]) {
      testWidgets("shows a restriction on gold with a warning sign in the $mode theme", (tester) async {
        await pumpComponent(
          tester,
          RuviaAnnouncementBanner(kind: AnnouncementKind.disruption, title: "Glätte", body: "Später.", endsAt: DateTime(2026, 12, 16, 12)),
          theme: theme,
        );

        final decoration = tester.widget<Container>(find.byType(Container).first).decoration! as BoxDecoration;
        expect(decoration.color, colors.goldSoft);
        expect(tester.widget<Icon>(find.byKey(const Key("ruviaAnnouncementIcon"))).icon, Icons.warning_amber_rounded);
      });

      testWidgets("shows any other kind on grey with an i in the $mode theme", (tester) async {
        for (final kind in [AnnouncementKind.information, AnnouncementKind.undefined]) {
          await pumpComponent(
            tester,
            RuviaAnnouncementBanner(kind: kind, title: "Neu", body: "Hier.", endsAt: DateTime(2026, 12, 31, 23, 59)),
            theme: theme,
          );

          final decoration = tester.widget<Container>(find.byType(Container).first).decoration! as BoxDecoration;
          expect(decoration.color, colors.track);
          expect(tester.widget<Icon>(find.byKey(const Key("ruviaAnnouncementIcon"))).icon, Icons.info_outline);
        }
      });
    }

    testWidgets("shows its title and text, and until when it shows when it is about every service", (tester) async {
      await pumpComponent(
        tester,
        RuviaAnnouncementBanner(
          kind: AnnouncementKind.disruption,
          title: "Glätte: Abholung bis zu 20 Minuten später",
          body: "Wegen Glatteis fahren unsere Busse heute langsamer.",
          endsAt: DateTime(2026, 12, 16, 12),
        ),
      );

      expect(find.text("Glätte: Abholung bis zu 20 Minuten später"), findsOneWidget);
      expect(find.text("Wegen Glatteis fahren unsere Busse heute langsamer."), findsOneWidget);
      final footer = tester.widget<Text>(find.byKey(const Key("ruviaAnnouncementFooter")));
      expect(footer.data, "Bis 16.12., 12:00 Uhr");
      expect(footer.style?.color, RuviaColors.light.inkMuted);
    });

    testWidgets("names the services it is about before until when it shows", (tester) async {
      await pumpComponent(
        tester,
        RuviaAnnouncementBanner(
          kind: AnnouncementKind.information,
          title: "Neue Haltestelle",
          body: "Am Klinikum.",
          serviceNames: const ["Rufbus Hagenow", "Rufbus Lübz"],
          endsAt: DateTime(2026, 12, 31, 23, 59),
        ),
      );

      expect(tester.widget<Text>(find.byKey(const Key("ruviaAnnouncementFooter"))).data, "Rufbus Hagenow, Rufbus Lübz · bis 31.12., 23:59 Uhr");
    });

    testWidgets("tells a screen reader its kind", (tester) async {
      final semantics = tester.ensureSemantics();
      await pumpComponent(
        tester,
        RuviaAnnouncementBanner(kind: AnnouncementKind.disruption, title: "Glätte", body: "Später.", endsAt: DateTime(2026, 12, 16, 12)),
      );

      expect(find.bySemanticsLabel("Einschränkung"), findsOneWidget);
      semantics.dispose();
    });

    testWidgets("hides itself through its button", (tester) async {
      var dismissed = 0;
      await pumpComponent(
        tester,
        RuviaAnnouncementBanner(
          kind: AnnouncementKind.information,
          title: "Neu",
          body: "Hier.",
          endsAt: DateTime(2026, 12, 31, 23, 59),
          onDismiss: () => dismissed++,
        ),
      );

      expect(find.byTooltip("Hinweis „Neu“ ausblenden"), findsOneWidget);
      await tester.tap(find.byKey(const Key("ruviaAnnouncementDismiss")));
      expect(dismissed, 1);
    });

    testWidgets("tells a screen reader which notice its button hides, and hides it from there", (tester) async {
      final semantics = tester.ensureSemantics();
      var dismissed = 0;
      await pumpComponent(
        tester,
        RuviaAnnouncementBanner(
          kind: AnnouncementKind.information,
          title: "Neue Haltestelle",
          body: "Am Klinikum.",
          endsAt: DateTime(2026, 12, 31, 23, 59),
          onDismiss: () => dismissed++,
        ),
      );

      final button = find.semantics.byPredicate(
        (node) => node.tooltip == "Hinweis „Neue Haltestelle“ ausblenden" && node.getSemanticsData().hasAction(SemanticsAction.tap),
      );
      expect(button, findsOne);
      tester.semantics.tap(button);
      expect(dismissed, 1);
      semantics.dispose();
    });

    testWidgets("leaves the room of its button at the right edge to the button", (tester) async {
      await pumpComponent(
        tester,
        RuviaAnnouncementBanner(kind: AnnouncementKind.information, title: "Neu", body: "Hier.", endsAt: DateTime(2026, 12, 31, 23, 59), onDismiss: () {}),
      );
      expect(tester.widget<Container>(find.byType(Container).first).padding, const EdgeInsets.fromLTRB(16, 12, 4, 12));

      await pumpComponent(
        tester,
        RuviaAnnouncementBanner(kind: AnnouncementKind.information, title: "Neu", body: "Hier.", endsAt: DateTime(2026, 12, 31, 23, 59)),
      );
      expect(tester.widget<Container>(find.byType(Container).first).padding, const EdgeInsets.fromLTRB(16, 12, 16, 12));
    });

    testWidgets("has no button to hide it without a way to", (tester) async {
      await pumpComponent(
        tester,
        RuviaAnnouncementBanner(kind: AnnouncementKind.information, title: "Neu", body: "Hier.", endsAt: DateTime(2026, 12, 31, 23, 59)),
      );

      expect(find.byKey(const Key("ruviaAnnouncementDismiss")), findsNothing);
    });
  });

  group("accessibility", () {
    testWidgets("passes the accessibility checks in light and dark, and with text at 200 %", (tester) async {
      await expectAccessibleInEveryMode(
        tester,
        (theme) => pumpComponent(
          tester,
          SingleChildScrollView(
            child: SizedBox(
              width: 360,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  RuviaAnnouncementBanner(
                    kind: AnnouncementKind.disruption,
                    title: "Glatteis im Amt Plau",
                    body: "Fahrten können später kommen.",
                    serviceNames: const ["Rufbus VLP"],
                    endsAt: DateTime(2026, 12, 20, 18),
                    onDismiss: () {},
                  ),
                  RuviaAnnouncementBanner(
                    kind: AnnouncementKind.information,
                    title: "Rufbus an den Feiertagen",
                    body: "Am 24. Dezember fährt der Rufbus bis 14 Uhr.",
                    endsAt: DateTime(2026, 12, 27),
                  ),
                ],
              ),
            ),
          ),
          theme: theme,
        ),
      );
    });
  });
}
