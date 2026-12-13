part of "theme_mode_cubit.dart";

class ThemeModeState extends Equatable {
  final ThemeMode themeMode;

  const ThemeModeState({this.themeMode = ThemeMode.system});

  ThemeModeState copyWith({ThemeMode? themeMode}) {
    return ThemeModeState(themeMode: themeMode ?? this.themeMode);
  }

  @override
  List<Object?> get props => [themeMode];
}
