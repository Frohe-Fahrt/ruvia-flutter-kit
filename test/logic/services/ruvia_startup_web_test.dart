@TestOn("browser")
library;

import "dart:js_interop";

import "package:flutter_test/flutter_test.dart";
import "package:flutter_web_plugins/flutter_web_plugins.dart";
import "package:ruvia_kit/ruvia_kit.dart";

@JS("document.head.insertAdjacentHTML")
external void _insertIntoHead(String position, String html);

void main() {
  tearDown(() => RuviaConstants.apiBaseUrl = null);

  test("gives the web build addresses without a #", () {
    // An app's index.html carries <base href="/">, which path URLs need; the test page does not.
    _insertIntoHead("afterbegin", '<base href="/">');

    startRuviaApp(const RuviaApiEnvironment(flavor: RuviaFlavor.stg, audience: RuviaAudience.passenger, apiUrlOverride: ""));

    expect(urlStrategy, isA<PathUrlStrategy>());
  });
}
