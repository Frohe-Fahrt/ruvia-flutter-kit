# ruvia_kit_example

A small app built like the RUVIA apps: it signs in to a RUVIA API with the kit's `LoginScreen` and `OneTimePasswordScreen`, then shows who is signed in.

```bash
flutter run -d ios                              # local API, http://localhost:4000/api/passenger
flutter run -d ios --target=lib/main_stg.dart   # staging
```

The kit's README says how to run it against a local API, on iOS and in the browser.
