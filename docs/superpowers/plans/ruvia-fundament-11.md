# The viewer carries roles: no tenant, organisation or membership in the kit — plan

> **Tracked in Cadre as `ruvia-fundament/11`.** REQUIRED SKILL: use `cadre:cadre` while implementing this plan. Its pull request's description has the line `Cadre: ruvia-fundament/11`.

> **For agentic workers:** REQUIRED SUB-SKILL: use `superpowers:executing-plans` to implement this plan task by task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** `ViewerRepo.me` reads `me { id email name roles }`, and `User` carries the roles as a list of `Role`. `Tenant`, `Organisation`, `Membership`, `OrganisationKind`, `PlatformRole` and the operator admin's label leave the package. Released as the tag `v0.5.0`.

**Architecture:** one wire enum, `Role`, for the three roles the API sends (`PLATFORM_ADMIN`, `DISPATCHER`, `DRIVER`), named through `getName(context)` as before. `User.roles` mirrors the schema's `[Role!]!`. Nothing else in the kit knew the removed models.

**Tech stack:** Flutter 3.47.2, `flutter_test`, the kit's `FakeApi` for repo tests.

**Spec:** [ruvia-fundament-11.md](../specs/ruvia-fundament-11.md). This plan covers this repo's part, the second of the milestone's three steps: ruvia-api, ruvia-flutter-kit, ruvia-portal. One pull request.

**Size:** 16 code files, 5 of them deleted, tests and docs not counted.

## Global constraints

- The API's contract comes from ruvia-api's pull request 20 of this milestone: `type User { id: ID!, email: String!, name: String, roles: [Role!]! }`, `enum Role { PLATFORM_ADMIN DISPATCHER DRIVER }`, the roles in that order, a passenger with none.
- The change breaks apps that read `platformRole` or `memberships`, so the version goes from 0.4.2 to 0.5.0 (AGENTS.md: a breaking change raises the minor version below 1.0).
- Everything authored is English; German only as values in `lib/l10n/app_de.arb` and `example/lib/l10n/app_de.arb`.
- `flutter gen-l10n`, `flutter analyze`, `dart format --line-length 160 lib test` and `flutter test` pass in the kit and in `example/` after the last edit.
- Skills for every task: `flutter-conventions-guide:flutter-conventions-guide`.

## Decisions

- **Role names.** Platform admin: "Platform admin" / "Plattform-Administration" (as before, under the new key `rolePlatformAdmin`). Driver: "Driver" / "Fahrdienst" (as before). Dispatcher: "Dispatcher in the dispatch centre" / "Disposition in der Leitstelle", the role line of the canvas boards `portal-home-*` and `portal-home-menu-*`, so the portal shows `Role.getName` as it is and names no role itself. Unknown value: "Other role" / "Andere Rolle" (as before).
- **Order of the enum:** `platformAdmin`, `dispatcher`, `driver`, `undefined`, the API's order.
- **No test names a tenant.** The `NotFoundError` test of `GraphqlService` uses `OnDemandService` as its example resource.

## Review focus

- A role value this version does not know arrives in `roles`: the user still loads, with `Role.undefined` in its place.
- An answer without `roles` (a `User` built from an older stored map): `roles` is empty, not null.
- A passenger: `roles` is empty.

Each has a test in Task 2.

---

### Task 1: `Role` names the three roles

**Files:** modify `lib/logic/models/enums/role.dart`, `lib/l10n/app_en.arb`, `lib/l10n/app_de.arb`, the three generated `lib/l10n/ruvia_kit_localizations*.dart`; test `test/logic/models/enums/role_test.dart`.

**Interfaces — produces:** `Role.platformAdmin` (`"PLATFORM_ADMIN"`), `Role.dispatcher`, `Role.driver`, `Role.undefined`; ARB keys `rolePlatformAdmin`, `roleDispatcher`, `roleDriver`, `roleUndefined`. `Role.operatorAdmin` and `roleOperatorAdmin` are gone.

- [ ] **Step 1:** in `role_test.dart`, `fromString` expects `PLATFORM_ADMIN` → `Role.platformAdmin`, `DISPATCHER`, `DRIVER`, and `OPERATOR_ADMIN` → `Role.undefined`; `getName` expects "Plattform-Administration", "Disposition in der Leitstelle", "Fahrdienst", "Andere Rolle".
- [ ] **Step 2:** `flutter test test/logic/models/enums/role_test.dart`. Expected: does not compile (`platformAdmin` is no member of `Role`).
- [ ] **Step 3:** change the enum and the ARB files as the Decisions say (descriptions: `Role: runs the RUVIA platform`, `Role: dispatches the service in the dispatch centre`); `flutter gen-l10n`.
- [ ] **Step 4:** the same test. Expected: all pass.
- [ ] **Step 5:** commit `feat: Role names platform admin, dispatcher and driver`.

### Task 2: the viewer carries roles, and the tenancy models are gone

**Files:** modify `lib/logic/models/user.dart`, `lib/logic/repos/viewer_repo.dart`, `lib/ruvia_kit.dart`, both ARB files and the generated localizations; delete `lib/logic/models/membership.dart`, `organisation.dart`, `tenant.dart`, `lib/logic/models/enums/platform_role.dart`, `organisation_kind.dart` and their five tests; tests `test/logic/models/user_test.dart`, `test/logic/repos/viewer_repo_test.dart`, `test/logic/services/graphql_service_test.dart`.

**Interfaces — consumes:** `Role` of Task 1. **Produces:** `User({required String id, required String email, String? name, List<Role> roles = const []})`, `User.fromMap`, `copyWith({id, email, name, roles})`, `props` `[id, email, name, roles]`; `ViewerRepo.me()` sending `query Me { me { id email name roles } }`.

- [ ] **Step 1:** `user_test.dart`: `fromMap` reads `"roles": ["PLATFORM_ADMIN", "DISPATCHER"]` as `[Role.platformAdmin, Role.dispatcher]`; `"roles": []` (a passenger) and a map without `roles` both give an empty list; `"roles": ["DISPATCHER", "AUDITOR"]` gives `[Role.dispatcher, Role.undefined]`; `copyWith(roles: [Role.driver])` replaces the roles only. `viewer_repo_test.dart`: the fake API answers `roles: ["DISPATCHER"]`; the test expects `user.roles == [Role.dispatcher]` and that the sent query holds `roles` and neither `memberships` nor `platformRole`.
- [ ] **Step 2:** `flutter test test/logic/models/user_test.dart test/logic/repos/viewer_repo_test.dart`. Expected: does not compile (`roles` is no parameter of `User`).
- [ ] **Step 3:** change `User` and the query; delete the five models with their tests, their exports and the ARB keys `organisationKind*` and `platformRole*`; `flutter gen-l10n`; in `graphql_service_test.dart` the `NotFoundError` example becomes `"resourceType": "OnDemandService", "resourceId": "s-1"`.
- [ ] **Step 4:** `flutter analyze && flutter test`. Expected: no issues, all tests pass.
- [ ] **Step 5:** commit `feat: the viewer carries roles, and tenant, organisation and membership leave the kit`.

### Task 3: the example shows the roles, and the release notes

**Files:** modify `example/lib/presentation/screens/home_screen.dart`, `example/test/main_common_test.dart`, `example/pubspec.lock` (through `flutter pub get`), `pubspec.yaml`, `README.md`, `CHANGELOG.md`.

**Interfaces — consumes:** `User.roles`, `Role.getName`.

- [ ] **Step 1:** in `main_common_test.dart`, the stored-session test's user is a dispatcher and the home shows `"Anja Petersen\nchristian.froh+disponent@googlemail.com\nDisposition in der Leitstelle"` under the German locale; a user without roles shows name and email alone.
- [ ] **Step 2:** `cd example && flutter test test/main_common_test.dart`. Expected: the new expectation fails (the roles are not shown).
- [ ] **Step 3:** the home's viewer text gains one line with the role names joined by ", ", left out when the user has none. `pubspec.yaml` version `0.5.0`; `cd example && flutter pub get`. README's repo line and a `## 0.5.0` entry in `CHANGELOG.md`, marked breaking, say what apps change: `platformRole` and `memberships` become `roles`.
- [ ] **Step 4:** in `example/`: `flutter gen-l10n && flutter analyze && dart format --line-length 160 --output=none --set-exit-if-changed lib test && flutter test`; the same in the kit. Expected: all pass, nothing to format.
- [ ] **Step 5:** commit `feat: the example shows the viewer's roles, and 0.5.0`.

### Task 4: check by hand

- [ ] Start ruvia-api from the worktree of its pull request 20 with its seeds, and run the example on the iOS simulator and in a browser against it. Sign in is not possible without a mailed code in a new account, so open a session for a seed user and look at home as a dispatcher, as a platform admin and as a passenger, in light and dark. No test account is created.
- [ ] Note everything that looks wrong, also outside this change.

### Task 5: final review

- [ ] Round 1 reviews the whole branch with `engineering-review:review-companion`; each later round reviews `git diff <last-reviewed-sha>..HEAD` with the earlier rulings as standing decisions. Every red and orange finding is fixed test-first or ruled on in the ledger. The review ends when a round is clean. Record here the commit each round reviewed up to.
- Round 1 reviewed up to `ab1581b`: no red finding, one orange (the pull request has to name its consumers; closed by the description of pull request 12), two yellow and one question, each ruled on or deferred in the pull request's thread. Nothing was committed after it, so the round is the last.

### Task 6: pull request

**Skills:** `cadre:pr-description`.

- [ ] Push the branch and open a draft pull request into `main`: title `feat: the viewer carries roles, and tenant, organisation and membership leave the kit (RUVIA Fundament 11/11)`, the description as `cadre:pr-description` says with the line `Cadre: ruvia-fundament/11`, and pictures of the example's home before and after.
- [ ] After the merge, which Christian decides: tag `v0.5.0` on `main`.
