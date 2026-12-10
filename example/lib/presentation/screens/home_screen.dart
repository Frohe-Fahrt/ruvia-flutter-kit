import "package:flutter/material.dart";
import "package:flutter_bloc/flutter_bloc.dart";
import "package:ruvia_kit/ruvia_kit.dart";
import "package:ruvia_kit_example/l10n/app_localizations.dart";
import "package:ruvia_kit_example/logic/cubit/main_cubit.dart";

/// Who is signed in, and signing out.
class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final textTheme = Theme.of(context).textTheme;
    final colors = RuviaColors.of(context);
    final compact = MediaQuery.sizeOf(context).width < RuviaSize.compactWindowMaxWidth;

    return Scaffold(
      body: SafeArea(
        child: Align(
          alignment: Alignment.topCenter,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: RuviaSize.contentMaxWidth),
            child: Padding(
              padding: const EdgeInsets.all(RuviaSpacing.space4),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const SizedBox(height: RuviaSpacing.space8),
                  const Align(alignment: Alignment.centerLeft, child: RuviaLogo()),
                  const SizedBox(height: RuviaSpacing.space12),
                  Text(l10n.homeTitle, style: textTheme.headlineSmall),
                  const SizedBox(height: RuviaSpacing.space2),
                  BlocBuilder<ViewerCubit, ViewerState>(
                    builder: (context, viewerState) {
                      final viewer = viewerState.viewer;
                      if (viewer == null) return const Align(alignment: Alignment.centerLeft, child: Spinner.inline());

                      return Text(
                        "${viewer.name ?? ""}\n${viewer.email}",
                        key: const Key("homeViewer"),
                        style: textTheme.bodyLarge?.copyWith(color: colors.inkMuted),
                      );
                    },
                  ),
                  // Like the sign-in steps: at the bottom on a phone, under the text elsewhere.
                  if (compact) const Spacer() else const SizedBox(height: RuviaSpacing.space6),
                  BlocBuilder<MainCubit, MainState>(
                    builder: (context, mainState) {
                      return SizedBox(
                        width: double.infinity,
                        child: RuviaButton.secondary(
                          key: const Key("homeLogoutButton"),
                          label: l10n.homeSignOut,
                          loading: mainState.loadingId == "loggingOut",
                          onPressed: () => context.read<MainCubit>().logout(),
                        ),
                      );
                    },
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
