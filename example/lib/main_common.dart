import "package:flutter/material.dart";
import "package:flutter_bloc/flutter_bloc.dart";
import "package:flutter_localizations/flutter_localizations.dart";
import "package:ruvia_kit/ruvia_kit.dart";
import "package:ruvia_kit_example/config/app_routes.dart";
import "package:ruvia_kit_example/config/constants.dart";
import "package:ruvia_kit_example/config/go_router.dart";
import "package:ruvia_kit_example/l10n/app_localizations.dart";
import "package:ruvia_kit_example/logic/cubit/main_cubit.dart";
import "package:ruvia_kit_example/logic/services/bloc_observer.dart";

Future<void> mainCommon({required String flavor}) async {
  Constants.apiEnvironment = RuviaApiEnvironment.fromParameter(flavor, audience: RuviaAudience.passenger);
  final GraphqlService graphqlService = startRuviaApp(Constants.apiEnvironment!);
  final AuthRepo authRepo = AuthRepo(graphqlService);
  final ViewerRepo viewerRepo = ViewerRepo(graphqlService);
  final ThemeModeStore themeModeStore = await ThemeModeStore.open();

  runApp(AppProviders(authRepo: authRepo, viewerRepo: viewerRepo, themeModeStore: themeModeStore, child: const MyApp()));
}

/// Every cubit, in tier order: the theme chosen, core cubits, then [MainCubit], then
/// screen cubits.
class AppProviders extends StatelessWidget {
  final AuthRepo authRepo;
  final ViewerRepo viewerRepo;
  final ThemeModeStore themeModeStore;
  final Widget child;

  const AppProviders({super.key, required this.authRepo, required this.viewerRepo, required this.themeModeStore, required this.child});

  @override
  Widget build(BuildContext context) {
    return MultiBlocProvider(
      providers: [
        // Takes the theme kept on the device before the app's first frame.
        BlocProvider<ThemeModeCubit>(create: (ctx) => ThemeModeCubit(themeModeStore: themeModeStore)..init()),
        BlocProvider<ViewerCubit>(create: (ctx) => ViewerCubit()),
        BlocProvider<MainCubit>(
          create: (ctx) => MainCubit(authRepo: authRepo, viewerRepo: viewerRepo, viewerCubit: BlocProvider.of<ViewerCubit>(ctx)),
        ),
        BlocProvider<LoginCubit>(create: (ctx) => LoginCubit(mainCubit: BlocProvider.of<MainCubit>(ctx))),
        BlocProvider<OneTimePasswordCubit>(create: (ctx) => OneTimePasswordCubit(mainCubit: BlocProvider.of<MainCubit>(ctx))),
      ],
      child: child,
    );
  }
}

class MyApp extends StatefulWidget {
  const MyApp({super.key});

  @override
  State<MyApp> createState() => _MyAppState();
}

class _MyAppState extends State<MyApp> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      Bloc.observer = MyGlobalObserver();
    });
  }

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<ThemeModeCubit, ThemeModeState>(
      builder: (context, themeModeState) {
        return MaterialApp.router(
          routerConfig: routerConfig,
          title: "RUVIA Kit",
          theme: themeData,
          darkTheme: darkThemeData,
          themeMode: themeModeState.themeMode,
          supportedLocales: AppLocalizations.supportedLocales,
          localizationsDelegates: const [
            AppLocalizations.delegate,
            RuviaKitLocalizations.delegate,
            GlobalMaterialLocalizations.delegate,
            GlobalWidgetsLocalizations.delegate,
            GlobalCupertinoLocalizations.delegate,
          ],
          // Signing out, or a session that runs out, leads back to the login.
          builder: (context, child) => BlocListener<MainCubit, MainState>(
            listenWhen: (previous, current) => previous.authenticated == true && current.authenticated == false,
            listener: (context, mainState) => routerConfig.goNamed(AppRoutes.login.name),
            child: child,
          ),
        );
      },
    );
  }
}
