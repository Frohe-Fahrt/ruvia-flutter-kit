# ruvia-flutter-kit with design system, GraphQL client and sign-in — plan

> **Tracked in Cadre as `ruvia-fundament/4`.** REQUIRED SKILL: use `cadre:cadre` while implementing this plan. Its pull request's description has the line `Cadre: ruvia-fundament/4`.

Spec: [ruvia-fundament-4.md](../specs/ruvia-fundament-4.md). This plan covers the whole milestone: one repo, `ruvia-flutter-kit`, one pull request, released as the tag `v0.1.0`.

**Goal:** a Flutter package, `ruvia_kit`, that the portal, the driver app and the passenger app depend on through a git tag. It carries the approved RUVIA design system (colours for light and dark, Poppins, spacing, radius, size and shadow tokens, and the Spinner, Button, Field and Logo components), a `GraphqlService` that keeps a session alive, and a sign-in screen with its cubit, in English and German. An example app shows the kit working against `ruvia-api`.

**Size:** about 20 Dart files in `lib/`, plus the pubspec, the two ARB files, the CI workflow and the example app; tests and docs not counted. It stays one pull request: the sign-in screen is built from the components and the theme, and the theme alone gives the apps nothing to sign in with. The spec ships all of it as one tag, and splitting it would renumber milestones 5 to 7.

## Decisions

> **Changed in 0.2.0.** Christian asked for the kit to follow fahrtenfinder_dashboard, the template of the RUVIA Flutter apps. The structure decisions below (`SignInCubit`, one `SignInScreen`, `RuviaTheme`, the example app) were replaced: see `CHANGELOG.md` 0.2.0 and the README. The decisions on the session, errors, layout and field still hold.

- **Package, not app.** The kit has no `MainCubit`, no router and no flavors; those stay in each app (#84 to #89 apply there). Its one cubit, `SignInCubit`, is a core cubit: it takes `SignInRepo` directly, and each app hands it to its `MainCubit` (#88).
- **Colours.** `Palette` holds every token of `tokens.json` as `static const Color`, light and dark (`bgLight`, `bgDark`, …), and the brand colours that are the same in both (`navy`, `mint`, `gold`, `green`). Widgets never read `Palette` directly: two modes need the colour of the current theme, so they read the `RuviaColors` theme extension (`RuviaColors.of(context).inkMuted`), which holds every token for one mode. This replaces #48's direct `Palette.*` use, which assumes one mode. `ColorScheme` maps the roles the brand book names (`primary`, `onPrimary`, `surface`, `onSurface` = ink, `onSurfaceVariant` = ink-muted, `outline` = line-strong, `outlineVariant` = line, `error`), and `scaffoldBackgroundColor` is `bg`.
- **Type.** Poppins in four families, one weight each (`Poppins`, `PoppinsMedium`, `PoppinsSemiBold`, `PoppinsBold`), bundled in the package, so a weight is set by swapping the family (#48). `RuviaFonts` holds the package-qualified names (`packages/ruvia_kit/PoppinsBold`), which work in the kit and in every app. The `TextTheme` maps the brand book's styles (`display` → `displaySmall`, `headline` → `headlineSmall`, `title-lg` → `titleLarge`, `title` → `titleMedium`, `body-lg` → `bodyLarge`, `body` → `bodyMedium`, `label` → `labelLarge`, `caption` → `bodySmall`); `number` lives in the `RuviaTextStyles` extension, with tabular figures.
- **Tokens stay in step with the design.** The repo keeps a copy of the approved `tokens.json` under `design/`, and a test reads it and compares every colour, text style, spacing, radius, size and shadow with the Dart constants. A changed token fails the test until the Dart side follows.
- **Session.** `GraphqlService` owns the session: it keeps it in memory, writes it to secure storage (`flutter_secure_storage`) through `SessionStore`, and sends `Authorization: Bearer <access token>`. Thirty seconds before the access token expires it refreshes first; an `UnauthenticatedError` with a session refreshes once and retries once. One refresh runs at a time, so parallel requests never spend the same refresh token twice. When the API refuses the refresh token, the service ends the session, tells its listeners through `sessionChanges`, and throws `SessionExpiredError`.
- **Errors.** `GraphqlService` maps `extensions.errorCode` to a sealed `RuviaApiError` family once (#19): `InvalidSignInCodeError`, `TooManyRequestsError` (with `retryAfter`), `InvalidRefreshTokenError`, `UnauthenticatedError`, `ForbiddenError`, `NotFoundError`, `ValidationError` (with `field` and `reasons`), `EmailDeliveryError`, `UnhandledError`, plus `NetworkError` for a request that got no answer and `SessionExpiredError`. Queries retry a network error twice; mutations never retry, since sending a code or a sign-in twice is not harmless.
- **Sign-in flow.** One `SignInScreen` shows the email step or the code step, as the cubit's state says, so the kit defines no routes: each app's router reacts to `signedIn`. Errors show under the field (`SignInErrorType`), as the Field component asks, not as toasts. The code field takes six digits, fills from the keyboard's one-time-code suggestion and signs in when the sixth digit arrives. After sign-in the cubit reads `me`; when `me` fails for lack of a network, the user stays signed in and the app can load `me` later. No connection and an email that could not be sent get messages of their own, so a tap never ends in silence.
- **Layout.** Content and buttons share one scroll view. On a phone (narrower than 600, Material's compact window class) the buttons sit at the bottom within reach of the thumb, and follow the field once the keyboard is up, so nothing pinned covers the error under it. In a wider window, a tablet or the portal in a browser, they follow the field. The content is at most 480 wide.
- **Field.** As the design system's `rv-field`, the error or helper sits flush left under the box, like the label above it, so `RuviaField` lays it out itself around a plain `TextField` rather than through the theme's decorator, which would indent it. A screen reader hears the label and the error as one field, is told the field is invalid for any error shown, and hears a new error as it appears.
- **Localization.** `RuviaKitLocalizations`, generated from `app_en.arb` (source) and `app_de.arb`; the class has its own name so it never collides with an app's `AppLocalizations`. Apps add its delegate.
- **Example app.** `example/` is a small app for iOS and the web: the kit's theme, `SignInCubit`, `SignInScreen`, and a signed-in page with `me` and sign-out. The API URL comes from `--dart-define=RUVIA_API_URL`, by default the passenger API on `localhost:4000`.
- **CI.** GitHub Actions runs `flutter analyze`, `dart format --line-length 160 --set-exit-if-changed` and `flutter test`, on the kit and the example.

## Skills

Every task loads `flutter-conventions-guide:flutter-conventions-guide`. Task 7 loads `cadre:cadre` and `cadre:pr-description`.

## Tasks

1. **Frame.** `pubspec.yaml` with the dependencies and fonts, `analysis_options.yaml`, `l10n.yaml`, `AGENTS.md` with the Skills table, `CLAUDE.md`, `.claude/settings.json`, README.
2. **Design system.** `design/tokens.json`, `Palette`, `RuviaColors`, `RuviaTextStyles`, `RuviaFonts`, `RuviaTheme.light` and `.dark`, `RuviaSpacing`, `RuviaRadius`, `RuviaSize`; the token test; `Spinner`, `RuviaButton`, `RuviaField`, `RuviaLogo` with widget tests.
3. **GraphQL client.** `RuviaApiError` family, `Session`, `SessionStore`, `GraphqlService`; tests against a fake HTTP client for headers, the refresh before expiry, the refresh after `UnauthenticatedError`, one refresh for parallel requests, the end of a refused session, the error mapping and the retries.
4. **Sign-in.** `User`, `SignInRepo` (`requestSignInCode`, `signIn`, `signOut`, `me`), `SignInCubit` and its state, `SignInScreen`, the ARB keys in English and German; cubit tests with a mocked repo and service, widget tests of both steps.
5. **Example app and CI.** `example/` for iOS and web, the CI workflow, the README's "Use it in an app".
6. **Manual test.** Sign in with the example app in the iOS simulator and in the browser against a local `ruvia-api`, in light and dark mode: a wrong code, a new code, the limit of five codes an hour, another email, a restart with the session kept, sign-out. The API sends no CORS headers yet, so the browser loads the web build through a local proxy on one origin.
7. **Final review, then the pull request.** Review the branch against the conventions and the spec, break each new branch once to see a test fail, then push and open the pull request into `main` with the `Cadre:` line and pictures of the screens from the manual test.

## After the merge

Tag `v0.1.0` on `main` and push the tag; that is the release.
