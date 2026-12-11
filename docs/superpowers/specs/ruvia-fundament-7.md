# RUVIA Fundament 7: Driver and passenger apps start with sign-in and ship staging builds

> Tracked in Cadre as `ruvia-fundament/7`. Implement it with the `cadre:cadre` skill ("start milestone ruvia-fundament/7"), which plans it and links its pull request to the milestone.

Plan: [RUVIA On-Demand plan](https://claude.ai/artifact/TiJsLtk8KeoWMjkEftZwYF), sections 8 and 11. Deploy order: ruvia-flutter-kit, then ruvia-driver, then ruvia-passenger.

One customer, one operator: the installation's tenant, authority and operator come from the seeds. No screen, email or GraphQL type, field or argument shows, lists, selects, creates or takes a tenant, an organisation or an operator; the server works on the installation's one tenant by itself (`ruvia-fundament/11`).

## Delivers

- **ruvia-flutter-kit**: the app shell both apps share (flavors, environment, startup order), in a new tag.
- **ruvia-driver**, first commit:
  - Flutter for iOS and Android, flavors `stg` and `prod`.
  - Sign-in through the kit for users with the `driver` role.
  - A home screen with the signed-in driver's name and email and sign-out. It shows no operator, organisation or tenant.
- **ruvia-passenger**, first commit:
  - Flutter for iOS, Android and web.
  - Sign-in through the kit, an empty home screen.
- **Both apps:**
  - `AGENTS.md`, `CLAUDE.md` and CI.
  - Staging builds to TestFlight and Google Play internal testing, tagged `stg-v<version>-<build>` so Cadre recognises them (plan, section 11).

## Deployable alone

Yes, in deploy order.

## Before deploying

- Christian creates both apps in App Store Connect and Google Play. Proposed bundle IDs: `de.frohefahrt.ruvia.driver` and `de.frohefahrt.ruvia.passenger`.
- Connect the store keys in Cadre then.
- Decide where the passenger web app is served.

## Out of scope

Background location and the forced update (their mechanics come from fahrtenfinder-driver in Phase 1), booking, tours.

## Designs

No canvas yet. Draw the screens before this milestone starts.
