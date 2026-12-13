import "package:flutter/material.dart";
import "package:flutter_bloc/flutter_bloc.dart";
import "package:ruvia_kit/config/ruvia_colors.dart";
import "package:ruvia_kit/config/ruvia_dimensions.dart";
import "package:ruvia_kit/l10n/ruvia_kit_localizations.dart";
import "package:ruvia_kit/logic/cubit/theme_mode/theme_mode_cubit.dart";
import "package:ruvia_kit/presentation/components/ruvia_segmented_choice.dart";

/// The choice of the app's theme, light, dark or the system's, and under it what the
/// system's means. It shows and changes the [ThemeModeCubit] the app provides; the app
/// puts its own heading above it, `RuviaKitLocalizations.themeModeTitle`.
class RuviaThemeModeChoice extends StatelessWidget {
  const RuviaThemeModeChoice({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = RuviaKitLocalizations.of(context)!;
    final colors = RuviaColors.of(context);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      spacing: RuviaSpacing.space2,
      children: [
        BlocBuilder<ThemeModeCubit, ThemeModeState>(
          builder: (context, themeModeState) {
            return RuviaSegmentedChoice<ThemeMode>(
              label: l10n.themeModeTitle,
              options: [
                RuviaSegmentedChoiceOption(value: ThemeMode.light, label: l10n.themeModeLight, key: const Key("themeMode-light")),
                RuviaSegmentedChoiceOption(value: ThemeMode.dark, label: l10n.themeModeDark, key: const Key("themeMode-dark")),
                RuviaSegmentedChoiceOption(value: ThemeMode.system, label: l10n.themeModeSystem, key: const Key("themeMode-system")),
              ],
              selected: themeModeState.themeMode,
              onChanged: context.read<ThemeModeCubit>().select,
            );
          },
        ),
        Text(l10n.themeModeSystemHint, style: Theme.of(context).textTheme.bodySmall?.copyWith(color: colors.inkMuted)),
      ],
    );
  }
}
