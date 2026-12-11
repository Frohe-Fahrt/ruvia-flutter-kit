# Address field, place picker and trip markers for the passenger app — plan

> **Tracked in Cadre as `ruvia-rufbus/3`.** REQUIRED SKILL: use `cadre:cadre` while implementing this plan. Its pull request's description has the line `Cadre: ruvia-rufbus/3 ruvia-flutter-kit`.

> **For agentic workers:** REQUIRED SUB-SKILL: use `superpowers:executing-plans` to implement this plan task by task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** the passenger app (and later the portal, in `ruvia-leitstelle/2`) finds a place by typing its address or by pointing at it on the map, and shows a trip's pick-up and drop-off on the kit's map. Released as the tag `v0.7.0`.

**Architecture:** the kit knows no GraphQL operation of an app: an app hands its address lookups to the kit as a `RuviaAddressSearch` (two methods, `addressSuggestions(text)` and `addressAt(latitude, longitude)`), which its repo implements against its own API. `RuviaAddressField` searches as the passenger types, through an `AddressSearchCubit` of its own, and opens `RuviaPlacePicker`, a full-screen map with a pin in its centre that looks up the address under the pin whenever the map comes to rest (`PlacePickerCubit`). `RuviaAreaMap` gains pick-up and drop-off markers, a start point and a callback when the camera rests. The typed errors of the passenger API's trip operations join `RuviaApiError`, so apps match them by type.

**Tech stack:** Flutter 3.47.2, maplibre_gl 0.28.1, `flutter_test`, `mocktail`.

**Spec:** [ruvia-rufbus-3.md](../specs/ruvia-rufbus-3.md). This plan covers the first of the milestone's two repos: ruvia-flutter-kit, then ruvia-passenger. One pull request.

**Size:** about 12 code files (8 new, 4 changed), tests and docs not counted.

## Global constraints

- A place is `RuviaPlace(label, latitude, longitude)`, WGS 84, the shape of the API's `Location`.
- Searching waits for a 300 ms pause in typing; text under 3 characters (trimmed) is not sent, as the API finds nothing for it. An answer for text that changed meanwhile is dropped.
- New typed errors, by `extensions.errorCode`: `OutsideAreaError`, `ServiceUnavailableError`, `NoOfferError`, `ProfileIncompleteError`, `BookingNotCancellableError`. `RuviaApiError` is sealed, so an app's exhaustive `switch` over it must add them: the version goes from 0.6.0 to 0.7.0, with a CHANGELOG note.
- Copy in German and English, kit ARB files; the API's own `message` is German and shown as it comes where the API explains a refusal.
- `flutter analyze`, `dart format --line-length 160 lib test` and `flutter test` pass in the kit and in `example/`.
- Skills for every task: `flutter-conventions-guide:flutter-conventions-guide`.

## Decisions

- **The field owns its search cubit.** Each `RuviaAddressField` creates and closes its own `AddressSearchCubit`, so two fields of a form never show each other's suggestions and an app provides nothing but the `RuviaAddressSearch`.
- **Picking on the map ends in an address.** The pin's position is looked up with `addressAt`; the picker returns the address the API answers, with its own coordinates, or nothing. A point with no address near it (`OutsideAreaError`) cannot be taken.
- **Where the picker starts** is the app's call (`start`): the field's place, else the one the app passes, else Germany. The passenger API has no centre of a service's area yet.
- **Markers are circles drawn by MapLibre** (pick-up primary, drop-off ink, both with a white ring and a white centre on the drop-off), so they need no sprite or font from the map style.
- **No example screen.** The example app stays the sign-in shell; the passenger app is the first user of the field and the picker.

## Tasks

1. Errors: the five classes in `lib/logic/exceptions.dart`, mapped in `GraphqlService._apiError`; tests in `graphql_service_test.dart`.
2. `RuviaPlace` (`lib/logic/models/ruvia_place.dart`) and `RuviaAddressSearch` (`lib/logic/services/ruvia_address_search.dart`); model test.
3. `AddressSearchErrorType` (`noConnection`, `unavailable`, `outsideArea`, `failed`, `of(error)`, `getMessage(context)`), `AddressSearchCubit` and its tests (debounce with `fakeAsync`, short text, stale answers, errors, clear).
4. `RuviaAddressField`: label above, suggestions under the field, Enter takes the first, typing after a choice takes it back, a map button opens the picker; widget tests.
5. `RuviaAreaMap`: `markers`, `center`, `onCenterIdle`; `RuviaMapMarker`/`RuviaMapMarkerType`; GeoJSON for markers; tests with `RecordingMapPlatform`, which learns to report a resting camera.
6. `PlacePickerCubit` and `RuviaPlacePicker` (`show(context, ...)` returns `RuviaPlace?`); tests.
7. ARB keys, `flutter gen-l10n`, exports, version 0.7.0, CHANGELOG, README.
8. Break checks by hand (the repo has no runner), pictures, pull request, merge, tag `v0.7.0`.
