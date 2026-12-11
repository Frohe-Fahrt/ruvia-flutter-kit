import "package:ruvia_kit/logic/models/enums/ruvia_audience.dart";
import "package:ruvia_kit/logic/models/enums/ruvia_flavor.dart";

/// The API an app talks to: its audience's API in the environment its flavor names.
/// `--dart-define=RUVIA_API_URL=<url>` overrides the address for every flavor.
class RuviaApiEnvironment {
  final RuviaFlavor flavor;
  final RuviaAudience audience;

  /// The address given with `--dart-define=RUVIA_API_URL`, empty when none was.
  final String apiUrlOverride;

  const RuviaApiEnvironment({required this.flavor, required this.audience, this.apiUrlOverride = const String.fromEnvironment("RUVIA_API_URL")});

  bool get staging => flavor == RuviaFlavor.stg;

  bool get production => flavor == RuviaFlavor.prod;

  /// The GraphQL endpoint. A production build has to name it with `RUVIA_API_URL`,
  /// as there is no production API yet; it never falls back to staging.
  String get apiBaseUrl {
    if (apiUrlOverride.isNotEmpty) return apiUrlOverride;

    return switch (flavor) {
      RuviaFlavor.local => "http://localhost:4000/api/${audience.name}",
      RuviaFlavor.stg => "https://ruvia-api-stg.fly.dev/api/${audience.name}",
      RuviaFlavor.prod => throw StateError("A production build names its API with --dart-define=RUVIA_API_URL=<url>."),
    };
  }

  /// The environment of the flavor an entry file names, for the app's [audience].
  static RuviaApiEnvironment fromParameter(String flavor, {required RuviaAudience audience}) {
    return RuviaApiEnvironment(flavor: RuviaFlavor.fromParameter(flavor), audience: audience);
  }
}
