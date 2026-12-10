# RUVIA Fundament 4: ruvia-flutter-kit with design system, GraphQL client and sign-in

> Tracked in Cadre as `ruvia-fundament/4`. Implement it with the `cadre:cadre` skill ("start milestone ruvia-fundament/4"), which plans it and links its pull request to the milestone.

Plan: [RUVIA On-Demand plan](https://claude.ai/artifact/TiJsLtk8KeoWMjkEftZwYF), section 8. Template: only the mechanics of the GraphQL client and app scaffold from the FahrtenFinder apps.

## Delivers

- The first commit of `Frohe-Fahrt/ruvia-flutter-kit`: a Flutter package, versioned by git tags (`v0.1.0`), with no deploy.
- Design system: implements the approved RUVIA design system (Claude Design, approved by Christian on 2026-12-10): https://claude.ai/artifact/L4jkYq6uewvSwG4gfFQt3A. Its tokens.json (themes light "Hell" and dark "Dunkel") is the source for colour, type, spacing, radius, shadow and size tokens; its README is the brand book (colour roles, trip statuses, logo, Flutter mapping: ThemeData + ColorScheme + a RuviaColors ThemeExtension). Example screens for passenger, driver and portal: https://claude.ai/artifact/UT4T7XbaBDvGLJGFuqyCNv. The kit ships Palette, themeData for light and dark, the Poppins font (weights 400, 500, 600, 700, bundled as assets, no Google Fonts at runtime), spacing and radius constants, and the shared Spinner, Button, Field and Logo components that the sign-in screens use.
- GraphQL client: a `GraphqlService` that attaches the access token, refreshes it when it expires, signs out on a revoked session, and maps error codes to typed exceptions.
- Sign-in as reusable screens and cubit: enter email, enter code, signed in; tokens in secure storage.
- Localization: English source ARB plus German. German replaces the French of the conventions' examples.
- `AGENTS.md` with the `## Skills` table (flutter-conventions-guide), `CLAUDE.md` holding `@AGENTS.md`, CI running `flutter analyze`, the formatter and `flutter test`.

## Deployable alone

Yes: a tag.

## Consumers

ruvia-portal (milestone 5), ruvia-driver and ruvia-passenger (milestone 7).

## Code files

`pubspec.yaml`, `lib/ruvia_kit.dart`, the palette, theme, components, `GraphqlService`, the sign-in cubit, state and screens, the ARB files, tests, CI.
