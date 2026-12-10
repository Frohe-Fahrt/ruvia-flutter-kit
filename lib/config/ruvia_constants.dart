/// The kit's runtime configuration. Each app sets it in `mainCommon`, before it
/// creates its `GraphqlService`.
class RuviaConstants {
  /// The GraphQL endpoint of the app's API, such as `https://…/api/passenger`.
  static String? apiBaseUrl;
}
