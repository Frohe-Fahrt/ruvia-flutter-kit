# Changelog

## 0.3.0

- `ViewerRepo.me` also loads the user's platform role and memberships: `User` has `platformRole` (`PlatformRole`, empty for most users) and `memberships`, each with its `Role`, `Organisation` (name and `OrganisationKind`) and `Tenant`. The enums name themselves through `getName(context)`, in English and German. Apps that build a `User` themselves keep working: both fields are optional.

## 0.2.0

Breaking: the kit follows the apps' Flutter conventions, with fahrtenfinder_dashboard as the template.

- `GraphqlService()` takes no endpoint: it sends to `RuviaConstants.apiBaseUrl`, which the app sets in `mainCommon`. Queries and mutations take an `operationName`.
- `SignInRepo` is split into `AuthRepo` (`requestSignInCode`, `signIn`, `signOut`) and `ViewerRepo` (`me`).
- `SignInCubit` is replaced by the core cubit `ViewerCubit` and the screen cubits `LoginCubit` and `OneTimePasswordCubit`, which take the app's `MainCubit` through the interface `RuviaMainCubit`. Restoring the session, signing out and an ended session move to the app's `MainCubit`.
- `SignInScreen` is split into `LoginScreen` and `OneTimePasswordScreen`, two routes of the app; they navigate through the callbacks `onCodeSent`, `onSignedIn` and `onChangeEmail`.
- `OneTimePasswordCubit` clears its state once signed in, so a route guard on `codeExpiresAt` keeps the used code step closed.
- `RuviaTheme.light` and `.dark` are now `themeData` and `darkThemeData`.
- The example app is built like an app: flavors, `mainCommon`, `Constants`, `MainCubit`, go_router, a global `BlocObserver` and its own copy in English and German.

## 0.1.0

- Design system from the approved RUVIA design: light and dark themes, colour and text-style theme extensions, spacing, radius and size constants, Poppins in four weights, and the `Spinner`, `RuviaButton`, `RuviaField` and `RuviaLogo` components.
- `GraphqlService`: access token on every request, refresh before expiry and after `UnauthenticatedError`, typed errors for every API error code.
- Sign-in by email code: `SignInRepo`, `SignInCubit` and `SignInScreen`, with the session in secure storage.
- Copy in English and German.
