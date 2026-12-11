# RUVIA Fundament 11: One customer, one operator: no screen and no API shows or takes a tenant, an organisation or an operator

> Tracked in Cadre as `ruvia-fundament/11`. Implement it with the `cadre:cadre` skill ("start milestone ruvia-fundament/11"), which plans it and links its pull request to the milestone.

Plan: https://claude.ai/artifact/TiJsLtk8KeoWMjkEftZwYF (sections 2, 5 and 6).

Christian decided on 2026-12-10: a RUVIA installation serves exactly one customer with exactly one transport operator. Milestones 2, 3 and 5 were built before that. They carry a role and a portal sign-in for the operator, memberships with organisation and tenant in `me`, the organisation on the portal's start page, and a `tenantId` argument on every portal operation. This milestone removes all of that, so that no later milestone builds a picker, a list or an access on top of it. `tenant_id` stays on the tables as an internal key.

## Delivers

- **ruvia-api**
  - Roles: `dispatcher`, `driver` and Frohe Fahrt's own `platform_admin`. The role `operator_admin` is gone from the membership roles, the policy, the GraphQL enum, the seeds and the docs; a migration removes existing `operator_admin` memberships. The operator has no sign-in: dispatchers maintain its vehicles, drivers and shifts (milestone 6).
  - Portal sign-in: dispatchers and platform admins only.
  - The server works on the installation's one tenant by itself. No query, mutation or input takes a tenant id, an organisation id or an operator id; this includes the operations of milestones 8, 9, 10 and 6. A platform admin and a passenger act on the same one tenant.
  - `me` in all three schemas: the user with name, email and roles (`dispatcher`, `driver`, `platform_admin`; none for a passenger). No type, field, argument or enum value in the three schemas shows or takes a tenant, an organisation, an organisation kind or a membership.
  - Seeds: the one tenant, its authority, its one operator, and one user each for platform admin, dispatcher, driver and passenger. The seeded operator admin is removed. The seeds stay the only place that creates a tenant, an authority or an operator.
  - Guardrail: a test reads the three GraphQL schemas and fails when a type, field, argument or enum value is named after a tenant, an organisation, an operator or a membership. It runs in `mix precommit`.
  - `docs/`: the tenancy and policy pages and the map describe one customer and one operator.
- **ruvia-flutter-kit**, new tag: the viewer carries name, email and roles, with German names for the roles. `Tenant`, `Organisation`, `Membership`, the organisation kinds and the label for operator admins are removed. The example app follows.
- **ruvia-portal**, on the new kit tag:
  - Start page and account menu show name, email and role. No organisation, no organisation kind, no tenant.
  - No repo, cubit or screen holds or passes a tenant id.
  - README, AGENTS.md and the repository description speak of the dispatch centre only.

## Rules

- For a dispatcher nothing changes except the missing organisation: services, areas, fares, vehicles, drivers and shifts work as before.
- `tenant_id` stays non-null on every tenant-owned table, and every read stays scoped by it. Tests keep a second tenant, which exists only in tests, to prove the scoping.
- One PR per repo, in the order ruvia-api, ruvia-flutter-kit, ruvia-portal. Between the API deploy and the portal deploy the staging portal does not work, because the API no longer accepts the arguments the old portal sends. That is acceptable before go-live; deploy both on the same day.

## Designs

Boards `portal-home-*` and `portal-home-menu-*` in the canvas, changed on 2026-12-10: the header, the start page and the account menu show the role only.

## Not in this milestone

Removing the tenancy tables or the `tenant_id` columns. Anything for several customers or several operators.

## Consumers

`ruvia-fundament/7` and every milestone of `ruvia-rufbus` and `ruvia-leitstelle` build on a `me` without memberships and on operations without a tenant id.
