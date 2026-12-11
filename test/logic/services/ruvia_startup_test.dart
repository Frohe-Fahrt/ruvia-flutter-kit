import "package:flutter_test/flutter_test.dart";
import "package:ruvia_kit/ruvia_kit.dart";

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() => RuviaConstants.apiBaseUrl = null);
  tearDown(() => RuviaConstants.apiBaseUrl = null);

  test("points the kit at the environment's API before it creates the GraphqlService", () {
    const environment = RuviaApiEnvironment(flavor: RuviaFlavor.stg, audience: RuviaAudience.driver, apiUrlOverride: "");

    final graphqlService = startRuviaApp(environment);

    expect(graphqlService, isA<GraphqlService>());
    expect(RuviaConstants.apiBaseUrl, "https://ruvia-api-stg.fly.dev/api/driver");
  });

  test("stops a production build that names no API before it sets anything", () {
    const environment = RuviaApiEnvironment(flavor: RuviaFlavor.prod, audience: RuviaAudience.driver, apiUrlOverride: "");

    expect(() => startRuviaApp(environment), throwsStateError);
    expect(RuviaConstants.apiBaseUrl, isNull);
  });
}
