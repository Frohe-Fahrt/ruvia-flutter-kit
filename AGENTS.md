# ruvia-flutter-kit

The shared Flutter package of the RUVIA apps (portal, driver, passenger): the design system, the GraphQL client, sign-in by email code and the area map. Each app adds it as a git dependency pinned to a tag.

## Skills

| Skill | When | Install |
| --- | --- | --- |
| `flutter-conventions-guide:flutter-conventions-guide` | Writing or editing Dart code, ARB files or tests | `claude plugin install flutter-conventions-guide@colette-club` |

Load each skill whose When fits the work before starting it, and name them in every subagent brief.

## Rules

- Everything in the code is English: names, docs, comments, tests, commit messages and PR descriptions. German appears only as copy in `lib/l10n/app_de.arb` and `example/lib/l10n/app_de.arb`.
- RUVIA is built new. No code and no domain model come from FahrtenFinder; only the mechanics of the GraphQL client served as a template.
- The design tokens come from the approved design system, mirrored in `design/tokens.json`. A token changes there and in `lib/config/` together; `test/config/design_tokens_test.dart` fails until both agree.
- Widgets read colours through `RuviaColors.of(context)`, so they follow light and dark; `Palette` holds the raw values.
- The kit talks to the RUVIA API only through `GraphqlService`, and knows nothing of it beyond the GraphQL schema.
- The structure follows fahrtenfinder_dashboard, the template of the RUVIA Flutter apps: repos over the one `GraphqlService`, the core cubit `ViewerCubit`, screen cubits that take only `mainCubit`. The kit's screen cubits reach the app's `MainCubit` through `RuviaMainCubit`; its screens navigate only through the callbacks the app passes in. `example/` is built like an app (`mainCommon`, `Constants`, `MainCubit`, go_router).
- Every app starts through `startRuviaApp(RuviaApiEnvironment.fromParameter(flavor, audience: ...))` in its `mainCommon`; the API addresses of the flavors live only in `RuviaApiEnvironment`.
- `flutter analyze`, `dart format --line-length 160` and `flutter test` pass, in the kit and in `example/`, before any change is done. CI runs the same checks.
- A release is a tag `vX.Y.Z` on `main`, with its entry in `CHANGELOG.md`. A change that breaks an app's use of the kit raises the minor version while the kit is below 1.0.

## Commands

```bash
flutter pub get
flutter gen-l10n          # after editing an ARB file; commit the generated files
flutter analyze
dart format --line-length 160 lib test
flutter test
flutter test --platform chrome test/logic/services/ruvia_startup_web_test.dart test/config/theme_data_web_test.dart test/presentation/components/map/ruvia_map_geojson_test.dart test/presentation/components/map/ruvia_route_arrow_test.dart test/presentation/components/map/ruvia_vehicle_badge_test.dart   # what only a browser shows, such as the mask clipped with numbers that are doubles there, or the route arrow and the vehicle badges drawn with their integers
cd example && flutter run -d ios                       # local API; --target=lib/main_stg.dart for staging
```
