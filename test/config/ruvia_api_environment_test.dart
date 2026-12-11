import "package:flutter_test/flutter_test.dart";
import "package:ruvia_kit/ruvia_kit.dart";

void main() {
  group("apiBaseUrl", () {
    test("is the developer's API on port 4000 for the local flavor", () {
      const environment = RuviaApiEnvironment(flavor: RuviaFlavor.local, audience: RuviaAudience.driver, apiUrlOverride: "");

      expect(environment.apiBaseUrl, "http://localhost:4000/api/driver");
    });

    test("is the staging API of the app's audience for the stg flavor", () {
      const passenger = RuviaApiEnvironment(flavor: RuviaFlavor.stg, audience: RuviaAudience.passenger, apiUrlOverride: "");
      const portal = RuviaApiEnvironment(flavor: RuviaFlavor.stg, audience: RuviaAudience.portal, apiUrlOverride: "");

      expect(passenger.apiBaseUrl, "https://ruvia-api-stg.fly.dev/api/passenger");
      expect(portal.apiBaseUrl, "https://ruvia-api-stg.fly.dev/api/portal");
    });

    test("takes RUVIA_API_URL over the flavor's address", () {
      const staging = RuviaApiEnvironment(flavor: RuviaFlavor.stg, audience: RuviaAudience.driver, apiUrlOverride: "http://localhost:4000/api/driver");
      const production = RuviaApiEnvironment(flavor: RuviaFlavor.prod, audience: RuviaAudience.driver, apiUrlOverride: "https://api.example.org/api/driver");

      expect(staging.apiBaseUrl, "http://localhost:4000/api/driver");
      expect(production.apiBaseUrl, "https://api.example.org/api/driver");
    });

    test("stops a production build that names no API, instead of falling back to staging", () {
      const environment = RuviaApiEnvironment(flavor: RuviaFlavor.prod, audience: RuviaAudience.driver, apiUrlOverride: "");

      expect(() => environment.apiBaseUrl, throwsA(isA<StateError>().having((error) => error.message, "message", contains("RUVIA_API_URL"))));
    });
  });

  group("fromParameter", () {
    test("reads the flavor and keeps the audience", () {
      final environment = RuviaApiEnvironment.fromParameter("stg", audience: RuviaAudience.passenger);

      expect(environment.flavor, RuviaFlavor.stg);
      expect(environment.audience, RuviaAudience.passenger);
    });

    test("refuses a flavor it does not know", () {
      expect(() => RuviaApiEnvironment.fromParameter("staging", audience: RuviaAudience.driver), throwsArgumentError);
    });
  });

  test("staging and production are true only for their own flavor", () {
    const local = RuviaApiEnvironment(flavor: RuviaFlavor.local, audience: RuviaAudience.driver);
    const staging = RuviaApiEnvironment(flavor: RuviaFlavor.stg, audience: RuviaAudience.driver);
    const production = RuviaApiEnvironment(flavor: RuviaFlavor.prod, audience: RuviaAudience.driver);

    expect([local.staging, staging.staging, production.staging], [false, true, false]);
    expect([local.production, staging.production, production.production], [false, false, true]);
  });
}
