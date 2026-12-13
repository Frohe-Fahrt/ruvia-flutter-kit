import "package:flutter_test/flutter_test.dart";
import "package:ruvia_kit/ruvia_kit.dart";

void main() {
  group("fromMap", () {
    test("reads a text published as text", () {
      final legalText = LegalText.fromMap({
        "id": "t-1",
        "kind": "CONDITIONS_OF_CARRIAGE",
        "version": 2,
        "url": null,
        "body": "§ 1 Geltung\n\n§ 2 Fahrpreis",
        "publishedAt": "2026-12-13T09:30:00Z",
      });

      expect(
        legalText,
        LegalText(
          id: "t-1",
          kind: LegalTextKind.conditionsOfCarriage,
          version: 2,
          body: "§ 1 Geltung\n\n§ 2 Fahrpreis",
          publishedAt: DateTime.utc(2026, 12, 13, 9, 30).toLocal(),
        ),
      );
    });

    test("reads a text published as a link", () {
      final legalText = LegalText.fromMap({
        "id": "t-2",
        "kind": "IMPRINT",
        "version": 1,
        "url": "https://www.vlp-mobil.de/impressum",
        "body": null,
        "publishedAt": "2026-12-13T09:30:00Z",
      });

      expect(legalText.kind, LegalTextKind.imprint);
      expect(legalText.url, "https://www.vlp-mobil.de/impressum");
      expect(legalText.body, isNull);
    });

    test("reads a kind it does not know as undefined", () {
      final legalText = LegalText.fromMap({
        "id": "t-3",
        "kind": "COOKIE_POLICY",
        "version": 1,
        "url": "https://a.example",
        "publishedAt": "2026-12-13T09:30:00Z",
      });

      expect(legalText.kind, LegalTextKind.undefined);
    });
  });

  group("paragraphs", () {
    test("parts the text at blank lines and drops empty ones", () {
      final legalText = LegalText(
        id: "t-1",
        kind: LegalTextKind.privacyNotice,
        version: 1,
        body: "Verantwortlich\nVLP GmbH\n\n  \n\nIhre Rechte\n \nAuskunft",
        publishedAt: DateTime(2026, 12, 13),
      );

      expect(legalText.paragraphs, ["Verantwortlich\nVLP GmbH", "Ihre Rechte", "Auskunft"]);
    });

    test("has none for a link", () {
      final legalText = LegalText(id: "t-2", kind: LegalTextKind.imprint, version: 1, url: "https://a.example", publishedAt: DateTime(2026, 12, 13));

      expect(legalText.paragraphs, isEmpty);
    });
  });
}
