import "package:flutter/material.dart";
import "package:flutter_bloc/flutter_bloc.dart";
import "package:go_router/go_router.dart";
import "package:ruvia_kit/ruvia_kit.dart";
import "package:ruvia_kit_example/config/app_routes.dart";
import "package:ruvia_kit_example/logic/cubit/main_cubit.dart";

/// Shows a spinner while the stored session is checked, then signs in or goes home.
class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _start());
  }

  Future<void> _start() async {
    final mainCubit = context.read<MainCubit>();
    await mainCubit.appStarted();
    if (!mounted) return;

    context.goNamed(mainCubit.state.authenticated == true ? AppRoutes.home.name : AppRoutes.login.name);
  }

  @override
  Widget build(BuildContext context) {
    return const Scaffold(body: Center(child: Spinner.page()));
  }
}
