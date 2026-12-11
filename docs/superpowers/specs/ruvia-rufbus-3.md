# RUVIA Rufbus buchen und fahren 3: Passenger app — passengers search addresses, book, cancel and see their rides

> Tracked in Cadre as `ruvia-rufbus/3`. Implement it with the `cadre:cadre` skill ("start milestone ruvia-rufbus/3"), which plans it and links its pull request to the milestone.

Plan: [RUVIA On-Demand plan](https://claude.ai/artifact/TiJsLtk8KeoWMjkEftZwYF), sections 5, 6 and 7. Deploy order: ruvia-flutter-kit, then ruvia-passenger.

One customer, one operator: the installation's tenant, authority and operator come from the seeds. No screen, email or GraphQL type, field or argument shows, lists, selects, creates or takes a tenant, an organisation or an operator; the server works on the installation's one tenant by itself (`ruvia-fundament/11`).

Requires milestones 1 and 2 (their GraphQL) and `ruvia-fundament/7` (the signed-in app shell).

## Delivers

- **ruvia-flutter-kit**: an address search field (search as typed, or pick a point on the map) and markers for pick-up and drop-off on the kit's map widget, in a new tag. The portal reuses them in `ruvia-leitstelle/2`.
- **ruvia-passenger** (iOS, Android and web), in German:
  - Account: after sign-in with a one-time code, name and phone number before the first booking; both can be changed later.
  - Request: pick-up and drop-off by address search or on the map, now or a later departure, the number of persons, wheelchairs and prams.
  - Offer: price, pick-up window and latest arrival, and a button to book it; when there is no offer, the reason.
  - Own rides: upcoming and past, with their state; an upcoming ride can be cancelled until pick-up.
  - Delete account in the app, with a confirmation: the App Store and Google Play require it.

## Out of scope

Favourite addresses, ratings, payment in the app, languages other than German.

## Deployable alone

Yes, in deploy order: the kit's tag, then a staging build of the app.

## Consumers

Passengers.

## Designs

No canvas yet. Draw the screens before this milestone starts.
