import "dart:async";

import "package:flutter/material.dart";
import "package:flutter_bloc/flutter_bloc.dart";
import "package:flutter_test/flutter_test.dart";
import "package:mocktail/mocktail.dart";
import "package:ruvia_kit/ruvia_kit.dart";
import "package:ruvia_kit/testing.dart";

import "../../../helpers/screen_test_harness.dart";

class MockLegalTextRepo extends Mock implements LegalTextRepo {}

void main() {
  late MockLegalTextRepo legalTextRepo;
  late LegalTextsCubit cubit;
  late List<Uri> opened;

  setUp(() {
    legalTextRepo = MockLegalTextRepo();
    cubit = LegalTextsCubit(legalTextRepo: legalTextRepo);
    opened = [];
    final previous = RuviaLegalTextScreen.debugOpenLink;
    RuviaLegalTextScreen.debugOpenLink = (url) async {
      opened.add(url);
      return true;
    };
    addTearDown(() => RuviaLegalTextScreen.debugOpenLink = previous);
  });

  tearDown(() => cubit.close());

  final conditions = LegalText(
    id: "t-2",
    kind: LegalTextKind.conditionsOfCarriage,
    version: 2,
    body: "§ 1 Geltung\nDiese Bedingungen gelten für den Rufbus.\n\n§ 2 Fahrpreis",
    publishedAt: DateTime(2026, 12, 13, 10),
  );
  final imprint = LegalText(
    id: "t-1",
    kind: LegalTextKind.imprint,
    version: 1,
    url: "https://www.vlp-mobil.de/impressum",
    publishedAt: DateTime(2026, 12, 12, 10),
  );

  Future<void> pumpScreen(WidgetTester tester, LegalTextKind kind) async {
    await pumpLocalizedScreen(
      tester,
      BlocProvider.value(
        value: cubit,
        child: RuviaLegalTextScreen(kind: kind),
      ),
    );
    await tester.pumpAndSettle();
  }

  testWidgets("shows the text's paragraphs, its version and when it came out", (tester) async {
    when(() => legalTextRepo.legalTexts()).thenAnswer((_) async => [imprint, conditions]);

    await pumpScreen(tester, LegalTextKind.conditionsOfCarriage);

    expect(find.text("Beförderungsbedingungen"), findsOneWidget);
    expect(find.text("Fassung 2 vom 13.12.2026"), findsOneWidget);
    expect(find.text("§ 1 Geltung\nDiese Bedingungen gelten für den Rufbus."), findsOneWidget);
    expect(find.text("§ 2 Fahrpreis"), findsOneWidget);
  });

  testWidgets("opens the page of a text published as a link", (tester) async {
    when(() => legalTextRepo.legalTexts()).thenAnswer((_) async => [imprint, conditions]);
    await pumpScreen(tester, LegalTextKind.imprint);

    expect(find.text("Dieser Text steht auf einer eigenen Seite."), findsOneWidget);
    await tester.tap(find.byKey(const Key("legalTextOpenPage")));

    expect(opened, [Uri.parse("https://www.vlp-mobil.de/impressum")]);
  });

  testWidgets("says when the kind is not published", (tester) async {
    when(() => legalTextRepo.legalTexts()).thenAnswer((_) async => [imprint]);

    await pumpScreen(tester, LegalTextKind.accessibilityStatement);

    expect(find.text("Erklärung zur Barrierefreiheit"), findsOneWidget);
    expect(find.text("Dieser Text ist noch nicht veröffentlicht."), findsOneWidget);
  });

  testWidgets("shows a spinner while the texts load", (tester) async {
    final answer = Completer<List<LegalText>>();
    when(() => legalTextRepo.legalTexts()).thenAnswer((_) => answer.future);

    await pumpLocalizedScreen(
      tester,
      BlocProvider.value(
        value: cubit,
        child: const RuviaLegalTextScreen(kind: LegalTextKind.conditionsOfCarriage),
      ),
    );
    await tester.pump();

    expect(find.byType(Spinner), findsOneWidget);
    answer.complete([conditions]);
    await tester.pumpAndSettle();
    expect(find.text("§ 2 Fahrpreis"), findsOneWidget);
  });

  testWidgets("goes back to the page it was opened from", (tester) async {
    when(() => legalTextRepo.legalTexts()).thenAnswer((_) async => [conditions]);
    await pumpLocalizedScreen(
      tester,
      BlocProvider.value(
        value: cubit,
        child: Builder(
          builder: (context) => TextButton(
            onPressed: () => Navigator.of(context).push(
              MaterialPageRoute(
                builder: (_) => BlocProvider.value(
                  value: cubit,
                  child: const RuviaLegalTextScreen(kind: LegalTextKind.conditionsOfCarriage),
                ),
              ),
            ),
            child: const Text("Anmelden"),
          ),
        ),
      ),
    );
    await tester.tap(find.text("Anmelden"));
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const Key("legalTextBack")));
    await tester.pumpAndSettle();

    expect(find.text("Anmelden"), findsOneWidget);
    expect(find.byType(RuviaLegalTextScreen), findsNothing);
  });

  testWidgets("offers no way back when opened from a link", (tester) async {
    when(() => legalTextRepo.legalTexts()).thenAnswer((_) async => [conditions]);

    await pumpScreen(tester, LegalTextKind.conditionsOfCarriage);

    expect(find.byKey(const Key("legalTextBack")), findsNothing);
  });

  group("accessibility", () {
    testWidgets("passes the accessibility checks in light and dark, and with text at 200 %", (tester) async {
      when(() => legalTextRepo.legalTexts()).thenAnswer((_) async => [imprint, conditions]);

      for (final kind in [LegalTextKind.conditionsOfCarriage, LegalTextKind.imprint]) {
        await expectAccessibleInEveryMode(
          tester,
          (theme) => pumpLocalizedScreen(
            tester,
            BlocProvider.value(
              value: cubit,
              child: RuviaLegalTextScreen(kind: kind),
            ),
            theme: theme,
          ),
        );
      }
    });
  });
}
