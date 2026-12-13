import "package:flutter_secure_storage/flutter_secure_storage.dart";
import "package:flutter_test/flutter_test.dart";
import "package:http/testing.dart";
import "package:ruvia_kit/ruvia_kit.dart";

import "../../helpers/fake_api.dart";

void main() {
  late FakeApi api;
  late GraphqlService graphqlService;
  late LegalTextRepo repo;

  setUp(() {
    FlutterSecureStorage.setMockInitialValues({});
    api = FakeApi();
    RuviaConstants.apiBaseUrl = "http://localhost:4000/api/passenger";
    graphqlService = GraphqlService(httpClient: MockClient(api.handle));
    repo = LegalTextRepo(graphqlService);
  });

  tearDown(() => graphqlService.close());

  group("legalTexts", () {
    test("returns the current texts in the API's order, without a session", () async {
      api.answer(
        "LegalTexts",
        (_) => dataResponse({
          "legalTexts": [
            {"id": "t-1", "kind": "IMPRINT", "version": 1, "url": "https://www.vlp-mobil.de/impressum", "body": null, "publishedAt": "2026-12-13T09:30:00Z"},
            {"id": "t-2", "kind": "PRIVACY_NOTICE", "version": 3, "url": null, "body": "Wir speichern …", "publishedAt": "2026-12-13T10:00:00Z"},
          ],
        }),
      );

      final legalTexts = await repo.legalTexts();

      expect([for (final legalText in legalTexts) (legalText.kind, legalText.version)], [(LegalTextKind.imprint, 1), (LegalTextKind.privacyNotice, 3)]);
      expect(api.requests.single.sentOperationName, "LegalTexts");
      expect(api.requests.single.authorization, isNull);
    });

    test("rethrows what the API answered", () async {
      api.answer("LegalTexts", (_) => errorResponse("ServiceUnavailableError"));

      await expectLater(repo.legalTexts(), throwsA(isA<ServiceUnavailableError>()));
    });
  });
}
