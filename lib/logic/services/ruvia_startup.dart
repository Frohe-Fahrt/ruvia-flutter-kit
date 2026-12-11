import "package:flutter/widgets.dart";
import "package:flutter_web_plugins/url_strategy.dart";
import "package:ruvia_kit/config/ruvia_api_environment.dart";
import "package:ruvia_kit/config/ruvia_constants.dart";
import "package:ruvia_kit/logic/services/graphql_service.dart";

/// Starts a RUVIA app, first thing in its `mainCommon`, in this order:
///
/// 1. reads the [environment]'s API address, which stops a production build that
///    names none before anything is set,
/// 2. points the kit at it ([RuviaConstants.apiBaseUrl]),
/// 3. gives the web build addresses without a `#`, so `/home` is the start page
///    (nothing happens on iOS and Android),
/// 4. initialises the Flutter binding,
/// 5. creates the app's one [GraphqlService], for every repo the app makes.
GraphqlService startRuviaApp(RuviaApiEnvironment environment) {
  final apiBaseUrl = environment.apiBaseUrl;
  RuviaConstants.apiBaseUrl = apiBaseUrl;
  usePathUrlStrategy();
  WidgetsFlutterBinding.ensureInitialized();

  return GraphqlService();
}
