# The app shell the RUVIA apps share: flavors, environment, startup order — plan

> **Tracked in Cadre as `ruvia-fundament/7`.** REQUIRED SKILL: use `cadre:cadre` while implementing this plan. Its pull request's description has the line `Cadre: ruvia-fundament/7`.

> **For agentic workers:** REQUIRED SUB-SKILL: use `superpowers:executing-plans` to implement this plan task by task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** the driver and passenger apps (and later the portal) start the same way: a flavor names the build, an environment picks the API of the app's audience, and one kit function runs the startup steps in a fixed order. Released as the tag `v0.6.0`.

**Architecture:** two bare enums, `RuviaFlavor` (`local`, `stg`, `prod`) and `RuviaAudience` (`portal`, `driver`, `passenger`), a `RuviaApiEnvironment` that turns both into the API's address, and `startRuviaApp(environment)`, which sets `RuviaConstants.apiBaseUrl`, switches the web build to path URLs, initialises the binding and returns the one `GraphqlService`. Each app keeps its own `mainCommon`, `Constants.apiEnvironment` and `MainCubit` (conventions #84 to #89); only the copied `ApiEnvironment` with the hardcoded staging host goes. The example app is the first user.

**Tech stack:** Flutter 3.47.2, `flutter_test`, `flutter_web_plugins` (SDK) for `usePathUrlStrategy`.

**Spec:** [ruvia-fundament-7.md](../specs/ruvia-fundament-7.md). This plan covers the first of the milestone's three steps: ruvia-flutter-kit, then ruvia-driver, then ruvia-passenger. One pull request.

**Size:** 9 code files (4 new, 1 deleted, 4 changed), tests and docs not counted.

## Global constraints

- Addresses: local `http://localhost:4000/api/<audience>`, staging `https://ruvia-api-stg.fly.dev/api/<audience>`, `<audience>` being `portal`, `driver` or `passenger`, the API's three paths. `--dart-define=RUVIA_API_URL=<url>` overrides every flavor.
- RUVIA has no production API yet. A `prod` build without `RUVIA_API_URL` stops at startup with a `StateError` that names the define; it never falls back to staging.
- The change adds API and removes nothing apps use, so the version goes from 0.5.0 to 0.6.0 (a new feature below 1.0 raises the minor version).
- Everything authored is English. `flutter analyze`, `dart format --line-length 160 lib test` and `flutter test` pass in the kit and in `example/` after the last edit.
- Skills for every task: `flutter-conventions-guide:flutter-conventions-guide`.

## Decisions

- **Session lifecycle stays in each app's `MainCubit`**, as decided for v0.2.0 (copy `example/`). The spec asks for flavors, environment and startup order; moving the session needs a breaking change to `RuviaMainCubit` and the portal.
- **An unknown flavor is an error**, not local: `RuviaFlavor.fromParameter("production")` throws an `ArgumentError`, so a typo in an entry file never ships a build that talks to the wrong API.
- **Path URLs on the web belong to the startup**: the passenger app runs in the browser like the portal, and both want `/home` rather than `/#/home`. On iOS and Android `usePathUrlStrategy` does nothing.
- **`startRuviaApp` is synchronous.** Nothing in it waits today; a later async step (crash reporting, forced update) makes it `Future<GraphqlService>` in a minor version.

## Review focus

- A `prod` entry file built without `RUVIA_API_URL`: startup stops with a message naming the define, and `RuviaConstants.apiBaseUrl` stays unset (Task 2).
- A flavor name with a typo (`"staging"`): an `ArgumentError`, not the local API (Task 1).
- `RUVIA_API_URL` given for the staging flavor, as the local checks do: the override wins (Task 1).
- An app that calls `startRuviaApp` and then builds `GraphqlService` itself: still the same address, as the service reads `RuviaConstants.apiBaseUrl` (Task 2).

---

### Task 1: flavors, audiences and the API environment

**Files:**
- Create: `lib/logic/models/enums/ruvia_flavor.dart`, `lib/logic/models/enums/ruvia_audience.dart`, `lib/config/ruvia_api_environment.dart`
- Modify: `lib/ruvia_kit.dart` (export the three)
- Test: `test/logic/models/enums/ruvia_flavor_test.dart`, `test/config/ruvia_api_environment_test.dart`

**Interfaces:**
- Produces: `enum RuviaFlavor { local, stg, prod; static RuviaFlavor fromParameter(String name) }`; `enum RuviaAudience { portal, driver, passenger }`; `class RuviaApiEnvironment { final RuviaFlavor flavor; final RuviaAudience audience; final String apiUrlOverride; const RuviaApiEnvironment({required this.flavor, required this.audience, this.apiUrlOverride = const String.fromEnvironment("RUVIA_API_URL")}); static RuviaApiEnvironment fromParameter(String flavor, {required RuviaAudience audience}); bool get staging; bool get production; String get apiBaseUrl; }`

- [ ] **Step 1: Write the failing tests.** `fromParameter` maps `"local"`, `"stg"`, `"prod"` and throws `ArgumentError` for `"staging"` and `""`. `apiBaseUrl`: local + driver → `http://localhost:4000/api/driver`; stg + passenger → `https://ruvia-api-stg.fly.dev/api/passenger`; stg + portal → `.../api/portal`; stg with `apiUrlOverride: "http://localhost:4000/api/driver"` → the override; prod with an override → the override; prod without one → `throwsA(isA<StateError>().having((e) => e.message, "message", contains("RUVIA_API_URL")))`. `staging` is true only for stg, `production` only for prod.
- [ ] **Step 2: Run** `flutter test test/logic/models/enums/ruvia_flavor_test.dart test/config/ruvia_api_environment_test.dart`. Expected: compile errors for the missing types.
- [ ] **Step 3: Implement** the three files. `fromParameter` on the environment uses `RuviaFlavor.fromParameter`. Doc comments say what each flavor is for (local: a developer's API on port 4000; stg: staging, built for TestFlight and Play internal testing; prod: the stores).
- [ ] **Step 4: Run** the two test files, then `flutter analyze`. Expected: all pass, no issues.
- [ ] **Step 5: Commit** `feat: flavors, audiences and the API address of each`.

### Task 2: the startup order

**Files:**
- Create: `lib/logic/services/ruvia_startup.dart`
- Modify: `lib/ruvia_kit.dart` (export), `pubspec.yaml` (`flutter_web_plugins: sdk: flutter`)
- Test: `test/logic/services/ruvia_startup_test.dart`

**Interfaces:**
- Consumes: `RuviaApiEnvironment.apiBaseUrl` (Task 1), `RuviaConstants.apiBaseUrl`, `GraphqlService()`.
- Produces: `GraphqlService startRuviaApp(RuviaApiEnvironment environment)`.

- [ ] **Step 1: Write the failing tests** (reset `RuviaConstants.apiBaseUrl` to null in `setUp` and `tearDown`): it sets `RuviaConstants.apiBaseUrl` to `https://ruvia-api-stg.fly.dev/api/driver` for stg + driver and returns a `GraphqlService`; for prod without an override it throws a `StateError` and `RuviaConstants.apiBaseUrl` stays null.
- [ ] **Step 2: Run** `flutter test test/logic/services/ruvia_startup_test.dart`. Expected: compile error.
- [ ] **Step 3: Implement** in this order, each a line: read `environment.apiBaseUrl` into a local (so a `StateError` leaves nothing set), set `RuviaConstants.apiBaseUrl`, `usePathUrlStrategy()`, `WidgetsFlutterBinding.ensureInitialized()`, `return GraphqlService()`. The doc comment lists the order and says the app calls it first in `mainCommon`, before any repo.
- [ ] **Step 4: Run** the test, then the whole suite and `flutter analyze`. Expected: pass.
- [ ] **Step 5: Commit** `feat: one startup order for every RUVIA app`.

### Task 3: the example starts through the shell; docs and release notes

**Files:**
- Delete: `example/lib/config/api_environment.dart`
- Modify: `example/lib/config/constants.dart` (`static RuviaApiEnvironment? apiEnvironment;`), `example/lib/main_common.dart`, `README.md` (the startup snippet and a section "Starting an app": entry files, native flavors `stg` and `prod`, `RUVIA_API_URL`, `10.0.2.2` for the Android emulator), `AGENTS.md` (rule: apps start through `startRuviaApp`), `CHANGELOG.md` (0.6.0), `pubspec.yaml` (`version: 0.6.0`)

**Interfaces:**
- Consumes: `RuviaApiEnvironment.fromParameter(flavor, audience: RuviaAudience.passenger)`, `startRuviaApp`.

- [ ] **Step 1:** `mainCommon` becomes `Constants.apiEnvironment = RuviaApiEnvironment.fromParameter(flavor, audience: RuviaAudience.passenger);` then `final GraphqlService graphqlService = startRuviaApp(Constants.apiEnvironment!);`, then the repos as before. Delete the example's `ApiEnvironment`.
- [ ] **Step 2: Run** in `example/`: `flutter analyze`, `flutter test`. Expected: pass (the existing `main_common_test.dart` still builds the providers).
- [ ] **Step 3:** docs and version, then `dart format --line-length 160 lib test` in both packages.
- [ ] **Step 4: Commit** `docs: how an app starts with the kit, and 0.6.0`.

### Task 4: final review

- [ ] Round 1 reviews the whole branch against the spec, the conventions and this plan's review focus; fix and record the commit reviewed up to and the rulings here. Later rounds review only `git diff <last-reviewed-sha>..HEAD`, listing earlier rulings as standing. Ends with a clean round.
- [ ] Manual check: `cd example && flutter run -d <iPhone simulator>` with the local API and with `--target=lib/main_stg.dart`, sign in and out once each; `flutter build web --target=lib/main_stg.dart` serves `/login` as a path.

### Task 5: pull request

- [ ] Load `cadre:pr-description`. Push `ruvia-fundament-7` and open the pull request into `main`, title `feat: the app shell every RUVIA app starts from (RUVIA Fundament 7/11)`, with the line `Cadre: ruvia-fundament/7`. After the merge: tag `v0.6.0` on the merge commit (annotated, as the earlier tags).
