/// The kit's runtime configuration. `startRuviaApp` sets it in the app's `mainCommon`,
/// before it creates the app's `GraphqlService`.
class RuviaConstants {
  /// The GraphQL endpoint of the app's API, such as `https://…/api/passenger`.
  static String? apiBaseUrl;
}
