/// Which build of an app this is, named by its entry file (`main_stg.dart` passes
/// `"stg"`). It picks the API the app talks to.
enum RuviaFlavor {
  /// A developer's build against an API on their own machine.
  local,

  /// The staging build, sent to TestFlight and Google Play's internal testing.
  stg,

  /// The build for the stores' customers.
  prod;

  /// The flavor an entry file names. A name it does not know is an error, so a typo
  /// never ships a build that talks to the wrong API.
  static RuviaFlavor fromParameter(String name) {
    return values.firstWhere((flavor) => flavor.name == name, orElse: () => throw ArgumentError.value(name, "name", "is no RUVIA flavor"));
  }
}
