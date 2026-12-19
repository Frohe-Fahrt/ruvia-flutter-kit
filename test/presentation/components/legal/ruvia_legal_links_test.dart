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
  late List<LegalText> textsOpened;

  setUp(() {
    legalTextRepo = MockLegalTextRepo();
    cubit = LegalTextsCubit(legalTextRepo: legalTextRepo);
    opened = [];
    textsOpened = [];
    final previous = RuviaLegalLinks.debugOpenLink;
    RuviaLegalLinks.debugOpenLink = (url) async {
      opened.add(url);
      return true;
    };
    addTearDown(() => RuviaLegalLinks.debugOpenLink = previous);
  });

  tearDown(() => cubit.close());

  final imprint = LegalText(id: "t-1", kind: LegalTextKind.imprint, version: 1, url: "https://www.vlp-mobil.de/impressum", publishedAt: DateTime(2026, 12, 13));
  final conditions = LegalText(id: "t-2", kind: LegalTextKind.conditionsOfCarriage, version: 2, body: "§ 1 Geltung", publishedAt: DateTime(2026, 12, 13));

  Future<void> pumpLinks(WidgetTester tester) async {
    await pumpComponent(
      tester,
      BlocProvider.value(
        value: cubit,
        child: SizedBox(width: 600, child: RuviaLegalLinks(onOpenText: textsOpened.add)),
      ),
    );
    await tester.pumpAndSettle();
  }

  testWidgets("loads the texts and lists them in the API's order", (tester) async {
    when(() => legalTextRepo.legalTexts()).thenAnswer((_) async => [imprint, conditions]);

    await pumpLinks(tester);

    expect(find.text("Impressum"), findsOneWidget);
    expect(find.text("Beförderungsbedingungen"), findsOneWidget);
    expect(tester.getTopLeft(find.text("Impressum")).dx, lessThan(tester.getTopLeft(find.text("Beförderungsbedingungen")).dx));
    expect(find.text("Datenschutzhinweise"), findsNothing);
  });

  testWidgets("marks a text on a page of its own as leaving the app", (tester) async {
    when(() => legalTextRepo.legalTexts()).thenAnswer((_) async => [imprint, conditions]);

    await pumpLinks(tester);

    expect(find.descendant(of: find.byKey(const Key("legalLink-imprint")), matching: find.byIcon(Icons.open_in_new)), findsOneWidget);
    expect(find.descendant(of: find.byKey(const Key("legalLink-conditionsOfCarriage")), matching: find.byIcon(Icons.open_in_new)), findsNothing);

    // Beside the name while both fit, the two centred in the link.
    final link = tester.getRect(find.byKey(const Key("legalLink-imprint")));
    final name = tester.getRect(find.text("Impressum"));
    final mark = tester.getRect(find.byIcon(Icons.open_in_new));
    expect(name.center.dy, moreOrLessEquals(link.center.dy, epsilon: 0.5));
    expect(mark.center.dy, moreOrLessEquals(name.center.dy, epsilon: 0.5));
    expect(mark.left, greaterThan(name.right));
  });

  testWidgets("opens a text published as a link at its page", (tester) async {
    when(() => legalTextRepo.legalTexts()).thenAnswer((_) async => [imprint, conditions]);
    await pumpLinks(tester);

    await tester.tap(find.text("Impressum"));

    expect(opened, [Uri.parse("https://www.vlp-mobil.de/impressum")]);
    expect(textsOpened, isEmpty);
  });

  testWidgets("hands a text published as text to the app", (tester) async {
    when(() => legalTextRepo.legalTexts()).thenAnswer((_) async => [imprint, conditions]);
    await pumpLinks(tester);

    await tester.tap(find.text("Beförderungsbedingungen"));

    expect(textsOpened, [conditions]);
    expect(opened, isEmpty);
  });

  testWidgets("shows nothing while no text is published, not even to a screen reader", (tester) async {
    final semantics = tester.ensureSemantics();
    when(() => legalTextRepo.legalTexts()).thenAnswer((_) async => []);

    await pumpLinks(tester);

    expect(tester.getSize(find.byType(RuviaLegalLinks)).height, 0);
    expect(find.byType(InkWell), findsNothing);
    expect(find.bySemanticsLabel("Rechtliches"), findsNothing);
    semantics.dispose();
  });

  testWidgets("names the row for a screen reader and each text as a link", (tester) async {
    final semantics = tester.ensureSemantics();
    when(() => legalTextRepo.legalTexts()).thenAnswer((_) async => [imprint]);

    await pumpLinks(tester);

    expect(find.bySemanticsLabel("Rechtliches"), findsOneWidget);
    expect(tester.getSemantics(find.text("Impressum")), isSemantics(isLink: true, label: "Impressum"));
    semantics.dispose();
  });

  group("accessibility", () {
    testWidgets("passes the accessibility checks in light and dark, and with text at 200 %", (tester) async {
      when(() => legalTextRepo.legalTexts()).thenAnswer((_) async => [imprint, conditions]);

      await expectAccessibleInEveryMode(
        tester,
        (theme) => pumpComponent(
          tester,
          BlocProvider.value(
            value: cubit,
            child: SizedBox(width: 600, child: RuviaLegalLinks(onOpenText: textsOpened.add)),
          ),
          theme: theme,
        ),
      );
    });

    testWidgets("in a narrow column, a long name with its mark of leaving the app passes the checks with text at 200 %", (tester) async {
      final conditionsAsLink = LegalText(
        id: "t-3",
        kind: LegalTextKind.conditionsOfCarriage,
        version: 3,
        url: "https://www.vlp-mobil.de/befoerderungsbedingungen",
        publishedAt: DateTime(2026, 12, 13),
      );
      when(() => legalTextRepo.legalTexts()).thenAnswer((_) async => [conditionsAsLink]);

      await expectAccessibleInEveryMode(
        tester,
        (theme) => pumpComponent(
          tester,
          BlocProvider.value(
            value: cubit,
            child: SizedBox(width: 240, child: RuviaLegalLinks(onOpenText: textsOpened.add)),
          ),
          theme: theme,
        ),
      );
    });
  });
}
