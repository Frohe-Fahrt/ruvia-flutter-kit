# ruvia_kit

The shared Flutter package of the RUVIA apps: the design system, the GraphQL client, sign-in by email code and the area map. The portal, the driver app and the passenger app use it; `example/` shows it on its own.

| Part | What it gives an app |
| --- | --- |
| Design system | `themeData` and `darkThemeData`, `RuviaColors` and `RuviaTextStyles` as theme extensions, `Palette`, spacing, radius and size constants, Poppins in four weights, and the components `Spinner`, `RuviaButton`, `RuviaField` and `RuviaLogo`. |
| GraphQL client | `GraphqlService`: the access token on every request, the session refreshed before it expires, typed errors. |
| Repos | `AuthRepo` (sign-in code, sign-in, sign-out) and `ViewerRepo` (`me`: the signed-in `User` with their roles; a `Role` is platform admin, dispatcher or driver, and a passenger has none). |
| Sign-in | The core cubit `ViewerCubit`, the screen cubits `LoginCubit` and `OneTimePasswordCubit`, and the `LoginScreen` and `OneTimePasswordScreen`; the session kept in secure storage. |
| Area map | `RuviaAreaMap`: OpenFreeMap through MapLibre, with service areas as outlined surfaces (`RuviaMapArea`, in order or faulty) and places to point at (`RuviaMapPoint`). |
| Copy | `RuviaKitLocalizations`, English and German. |

The kit follows the apps' Flutter conventions (`flutter-conventions-guide`), with fahrtenfinder_dashboard as the template: three cubit tiers, `mainCommon`, `Constants`, go_router. The kit has no app of its own, so its screen cubits take the app's `MainCubit` through the interface `RuviaMainCubit`, and its screens hand navigation back to the app through callbacks.

## Use it in an app

Add the kit as a git dependency, pinned to a tag:

```yaml
dependencies:
  ruvia_kit:
    git:
      url: git@github.com:Frohe-Fahrt/ruvia-flutter-kit.git
      ref: v0.6.0
```

The app's `MainCubit` implements `RuviaMainCubit`: it holds `authRepo`, `viewerRepo` and `viewerCubit`, and `updateAuthenticated` marks the app signed in. It also does what the dashboard's `MainCubit` does: `appStarted` restores the stored session and loads the viewer, `logout` signs out, and a session that ends without a logout (`graphqlService.sessionChanges` emits null) signs the app out with a notice. `example/lib/logic/cubit/main_cubit.dart` is the template.

`mainCommon` starts the app through the kit, which creates the one `GraphqlService`, then provides the cubits in tier order:

```dart
Future<void> mainCommon({required String flavor}) async {
  Constants.apiEnvironment = RuviaApiEnvironment.fromParameter(flavor, audience: RuviaAudience.driver);
  final GraphqlService graphqlService = startRuviaApp(Constants.apiEnvironment!);
  final AuthRepo authRepo = AuthRepo(graphqlService);
  final ViewerRepo viewerRepo = ViewerRepo(graphqlService);

  runApp(
    MultiBlocProvider(
      providers: [
        BlocProvider<ViewerCubit>(create: (ctx) => ViewerCubit()),
        BlocProvider<MainCubit>(
          create: (ctx) => MainCubit(authRepo: authRepo, viewerRepo: viewerRepo, viewerCubit: BlocProvider.of<ViewerCubit>(ctx)),
        ),
        BlocProvider<LoginCubit>(create: (ctx) => LoginCubit(mainCubit: BlocProvider.of<MainCubit>(ctx))),
        BlocProvider<OneTimePasswordCubit>(create: (ctx) => OneTimePasswordCubit(mainCubit: BlocProvider.of<MainCubit>(ctx))),
      ],
      child: const MyApp(),
    ),
  );
}
```

`MyApp` gives the theme and the kit's localizations to `MaterialApp.router`, and the routes hand the screens their way on:

```dart
MaterialApp.router(
  routerConfig: routerConfig,
  theme: themeData,
  darkTheme: darkThemeData,
  supportedLocales: AppLocalizations.supportedLocales,
  localizationsDelegates: const [
    AppLocalizations.delegate,
    RuviaKitLocalizations.delegate,
    GlobalMaterialLocalizations.delegate,
    GlobalWidgetsLocalizations.delegate,
    GlobalCupertinoLocalizations.delegate,
  ],
);

LoginScreen(
  sessionExpired: context.read<MainCubit>().state.sessionExpired,
  onCodeSent: () => context.pushNamed(AppRoutes.oneTimePassword.name),
);
OneTimePasswordScreen(
  onSignedIn: () => context.goNamed(AppRoutes.home.name),
  onChangeEmail: () => context.pop(),
);
```

- `LoginScreen` sends the code, sets up the `OneTimePasswordCubit` and calls `onCodeSent`. `OneTimePasswordScreen` signs in, loads the viewer into the `ViewerCubit`, calls `mainCubit.updateAuthenticated(value: true)`, then `onSignedIn`.
- `OneTimePasswordCubit.state.codeExpiresAt` is set when a code is sent and cleared once signed in: the app's router opens the code route only while it is set, as `example/lib/config/go_router.dart` does.
- Each app talks to its own API: `/api/portal`, `/api/driver` or `/api/passenger`. A user who may not use that API gets no email, and a code typed anyway gets "This code does not match": the API does not tell whether an account exists.
- When the API refuses to refresh the session, `GraphqlService` ends it and `sessionChanges` emits null; the app's `MainCubit` signs out, and the login says the session has ended.

## Starting an app

Every RUVIA app starts the same way, so the address of its API and the order of its first steps live here once.

- **Flavors.** An entry file per flavor calls `mainCommon(flavor: ...)` and nothing else: `main_stg.dart` passes `"stg"`, `main_prod.dart` `"prod"`, and a development entry `"local"`. `RuviaFlavor.fromParameter` refuses any other name. The mobile apps build the native flavors `stg` and `prod` (Android `productFlavors`, iOS schemes of the same names): `flutter run --flavor stg --target lib/main_stg.dart`.
- **Environment.** `RuviaApiEnvironment.fromParameter(flavor, audience: ...)` gives the API of the app's audience (`RuviaAudience.portal`, `driver` or `passenger`):

  | Flavor | API |
  | --- | --- |
  | `local` | `http://localhost:4000/api/<audience>` |
  | `stg` | `https://ruvia-api-stg.fly.dev/api/<audience>` |
  | `prod` | none yet: the build names it with `--dart-define=RUVIA_API_URL=<url>`, or stops at startup |

  `--dart-define=RUVIA_API_URL=<url>` overrides the address for every flavor, for example a staging build against a local API. The Android emulator reaches the developer's machine at `10.0.2.2`, not `localhost`.
- **Startup order.** `startRuviaApp(environment)` comes first in `mainCommon`: it reads the address (a production build without one stops here), points the kit at it, gives the web build addresses without a `#`, initialises the Flutter binding and returns the `GraphqlService` every repo is made with. An app that used `usePathUrlStrategy` itself drops that call.

## The area map

`RuviaAreaMap(areas: [...], points: [...])` fills the space it is given. It draws OpenFreeMap's Positron style, Dark in the dark theme, and frames every area and point above the map data's attribution, bottom right; zoom buttons sit top right. On the web the mouse wheel scrolls the page, and the buttons and a double click zoom. It draws no more than it is given: picking, drawing or editing areas is not part of it.

```dart
SizedBox(
  height: 320,
  child: RuviaAreaMap(
    areas: [
      RuviaMapArea(geometry: feature.geometry),
      RuviaMapArea(geometry: faulty.geometry, type: RuviaMapAreaType.faulty),
    ],
    points: [RuviaMapPoint(latitude: 53.41, longitude: 12.03)],
  ),
);
```

- An area's `geometry` is a GeoJSON Polygon or MultiPolygon in WGS 84, as the API gives it. A regular area is a surface in primary with a solid outline; a faulty one is in error with a dashed outline; a point is a ring in error.
- The outlines are drawn from the rings themselves, so a polygon that crosses itself into no area at all, which MapLibre would drop as a surface, still shows.
- On iOS the map needs iOS 15.5 (`platform :ios, '15.5'` in the app's Podfile, and the same deployment target in Xcode). On the web it is maplibre-gl-js, which the plugin loads from unpkg.com, and the tiles come from tiles.openfreemap.org: a Content-Security-Policy must allow both.
- Widget tests have no native map: `addTearDown(useMapPlaceholder())` from `package:ruvia_kit/testing.dart` makes every map an empty box.

## How the session works

```mermaid
sequenceDiagram
  participant App
  participant Service as GraphqlService
  participant API as RUVIA API
  App->>Service: performQuery(me)
  alt access token expires within 30 s
    Service->>API: refreshSession(refreshToken)
    API-->>Service: new access and refresh token
    Service->>Service: store the session, emit it on sessionChanges
  end
  Service->>API: me, Authorization: Bearer access token
  alt UnauthenticatedError
    Service->>API: refreshSession, once
    Service->>API: me again
  end
  API-->>Service: data, or errors with extensions.errorCode
  Service-->>App: QueryResult, or a RuviaApiError
```

- One refresh runs at a time; requests that need it wait for it. Refresh tokens are single-use, so two refreshes at once would end the session.
- `InvalidRefreshTokenError` on a refresh ends the session: it is removed from storage, `sessionChanges` emits null and the request throws `SessionExpiredError`.
- A query that gets no answer is sent twice more, two seconds apart, then throws `NetworkError`. A mutation is sent once: sending a code twice is not harmless.
- Every `extensions.errorCode` of the API has its `RuviaApiError` subclass in `lib/logic/exceptions.dart`; an unknown code becomes `UnhandledError`.

## Design tokens

`design/tokens.json` is the token file of the approved design system ([design system](https://claude.ai/artifact/L4jkYq6uewvSwG4gfFQt3A), [example screens](https://claude.ai/artifact/UT4T7XbaBDvGLJGFuqyCNv)). `lib/config/` mirrors it in Dart, and `test/config/design_tokens_test.dart` compares every colour, shadow, type style, spacing, radius and size with it. A design change replaces `design/tokens.json` first, then the Dart side until the test passes.

Poppins (Regular, Medium, SemiBold, Bold) comes from [google/fonts](https://github.com/google/fonts/tree/main/ofl/poppins) under the SIL Open Font License, `assets/fonts/OFL.txt`. Each weight is its own family, so a style sets its weight by its font family.

## Run the example

The example is built like an app: `main.dart` (the local API) and `main_stg.dart` (staging) call `mainCommon`, and `MainCubit`, go_router and the global `BlocObserver` follow the dashboard. It signs in to the passenger API and shows who signed in.

Start the API first (`mix phx.server` in ruvia-api, port 4000); in development it writes each sign-in code to its log.

```bash
cd example
flutter run -d ios
flutter run -d ios --target=lib/main_stg.dart
```

`--dart-define=RUVIA_API_URL=...` points either flavor at another API. In the browser the app and the API must share an origin, because the API sends no CORS headers yet: build with `RUVIA_API_URL` pointing at a local proxy, and let that proxy serve `example/build/web` and forward `/api` to the API.

## Develop

```bash
flutter pub get
flutter gen-l10n          # after editing lib/l10n/app_en.arb or app_de.arb
flutter analyze
dart format --line-length 160 lib test
flutter test
```

`lib/l10n/app_en.arb` is the source of the copy; `app_de.arb` holds the German. The generated `ruvia_kit_localizations*.dart` files are committed.

## Release

1. Add the version's entry to `CHANGELOG.md` and set `version` in `pubspec.yaml`.
2. Merge to `main`, then tag the merge commit `vX.Y.Z` and push the tag.
3. Raise the `ref` in each app.
