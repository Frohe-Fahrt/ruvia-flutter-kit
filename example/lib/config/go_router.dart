import "package:flutter/material.dart";
import "package:flutter_bloc/flutter_bloc.dart";
import "package:go_router/go_router.dart";
import "package:ruvia_kit/ruvia_kit.dart";
import "package:ruvia_kit_example/config/app_routes.dart";
import "package:ruvia_kit_example/logic/cubit/main_cubit.dart";
import "package:ruvia_kit_example/presentation/screens/home_screen.dart";
import "package:ruvia_kit_example/presentation/screens/splash_screen.dart";

final GoRouter routerConfig = GoRouter(
  routes: routes,
  redirect: (context, goRouterState) {
    final bool? authenticated = context.read<MainCubit>().state.authenticated;
    final location = goRouterState.matchedLocation;
    final onSignInStep = location == "/${AppRoutes.login.name}" || location == "/${AppRoutes.oneTimePassword.name}";

    // The splash checks the stored session first, then moves on.
    if (authenticated == null) return location == "/" ? null : "/";
    if (authenticated && onSignInStep) return "/${AppRoutes.home.name}";
    if (!authenticated && location == "/${AppRoutes.home.name}") return "/${AppRoutes.login.name}";
    // The code step needs a code sent from the login step.
    if (location == "/${AppRoutes.oneTimePassword.name}" && context.read<OneTimePasswordCubit>().state.codeExpiresAt == null) {
      return "/${AppRoutes.login.name}";
    }
    return null;
  },
);

final List<RouteBase> routes = [
  GoRoute(
    name: AppRoutes.splash.name,
    path: "/",
    pageBuilder: (context, goRouterState) => MaterialPage(key: goRouterState.pageKey, name: AppRoutes.splash.name, child: const SplashScreen()),
  ),
  GoRoute(
    name: AppRoutes.login.name,
    path: "/${AppRoutes.login.name}",
    pageBuilder: (context, goRouterState) => MaterialPage(
      key: goRouterState.pageKey,
      name: AppRoutes.login.name,
      child: LoginScreen(sessionExpired: context.read<MainCubit>().state.sessionExpired, onCodeSent: () => context.pushNamed(AppRoutes.oneTimePassword.name)),
    ),
  ),
  GoRoute(
    name: AppRoutes.oneTimePassword.name,
    path: "/${AppRoutes.oneTimePassword.name}",
    pageBuilder: (context, goRouterState) => MaterialPage(
      key: goRouterState.pageKey,
      name: AppRoutes.oneTimePassword.name,
      child: OneTimePasswordScreen(onSignedIn: () => context.goNamed(AppRoutes.home.name), onChangeEmail: () => context.pop()),
    ),
  ),
  GoRoute(
    name: AppRoutes.home.name,
    path: "/${AppRoutes.home.name}",
    pageBuilder: (context, goRouterState) => MaterialPage(key: goRouterState.pageKey, name: AppRoutes.home.name, child: const HomeScreen()),
  ),
];
