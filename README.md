# ruvia_kit

The shared Flutter package of the RUVIA apps: the design system, the GraphQL client and sign-in by email code. The portal, the driver app and the passenger app use it; `example/` shows it on its own.

| Part | What it gives an app |
| --- | --- |
| Design system | `RuviaTheme.light` and `.dark`, `RuviaColors` and `RuviaTextStyles` as theme extensions, `Palette`, spacing, radius and size constants, Poppins in four weights, and the components `Spinner`, `RuviaButton`, `RuviaField` and `RuviaLogo`. |
| GraphQL client | `GraphqlService`: the access token on every request, the session refreshed before it expires, typed errors. |
| Sign-in | `SignInRepo`, `SignInCubit` and `SignInScreen`: email, code, signed in; the session kept in secure storage. |
| Copy | `RuviaKitLocalizations`, English and German. |

## Use it in an app

Add the kit as a git dependency, pinned to a tag:

```yaml
dependencies:
  ruvia_kit:
    git:
      url: git@github.com:Frohe-Fahrt/ruvia-flutter-kit.git
      ref: v0.1.0
```

Wire one `GraphqlService` for the app's API, give the theme and the kit's localizations to the app, and route on `SignInState`:

```dart
final graphqlService = GraphqlService(endpoint: apiUrl, sessionStore: const SessionStore());
final signInRepo = SignInRepo(graphqlService);

BlocProvider(
  create: (_) => SignInCubit(signInRepo: signInRepo)..init(),
  child: MaterialApp.router(
    theme: RuviaTheme.light,
    darkTheme: RuviaTheme.dark,
    supportedLocales: RuviaKitLocalizations.supportedLocales,
    localizationsDelegates: const [
      RuviaKitLocalizations.delegate,
      AppLocalizations.delegate,
      GlobalMaterialLocalizations.delegate,
      GlobalWidgetsLocalizations.delegate,
      GlobalCupertinoLocalizations.delegate,
    ],
    routerConfig: router,
  ),
);
```

- Until `sessionChecked` is true the app shows a splash; then `signedIn` decides between `SignInScreen` and the app. The screen never navigates itself.
- Each app talks to its own API: `/api/portal`, `/api/driver` or `/api/passenger`. A user who may not use that API gets "This code does not match", as the API refuses the sign-in.
- When the API refuses to refresh the session, `GraphqlService` ends it, the cubit signs out and the sign-in screen says the session has ended.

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

The example signs in to a RUVIA API and shows who signed in. Start the API first (`mix phx.server` in ruvia-api, port 4000); in development it writes each sign-in code to its log.

```bash
cd example
flutter run -d ios --dart-define=RUVIA_API_URL=http://localhost:4000/api/passenger
```

In the browser the app and the API must share an origin, because the API sends no CORS headers yet: build with `RUVIA_API_URL` pointing at a local proxy, and let that proxy serve `example/build/web` and forward `/api` to the API.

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
