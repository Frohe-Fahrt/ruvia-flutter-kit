/// Which RUVIA API the example signs in to, chosen by the flavor's entry file.
class ApiEnvironment {
  final String parameterName;

  const ApiEnvironment._({required this.parameterName});

  bool get staging => parameterName == "stg";

  /// The passenger API; `--dart-define=RUVIA_API_URL=...` picks another.
  String get apiBaseUrl {
    if (staging) return const String.fromEnvironment("RUVIA_API_URL", defaultValue: "https://ruvia-api-stg.fly.dev/api/passenger");
    return const String.fromEnvironment("RUVIA_API_URL", defaultValue: "http://localhost:4000/api/passenger");
  }

  static ApiEnvironment fromParameter(String name) {
    if (name == "stg") return const ApiEnvironment._(parameterName: "stg");
    return const ApiEnvironment._(parameterName: "local");
  }
}
