import "package:bloc/bloc.dart";
import "package:equatable/equatable.dart";
import "package:flutter/material.dart";
import "package:ruvia_kit/logic/services/theme_mode_store.dart";

part "theme_mode_state.dart";

/// The theme the user chose for the app: light, dark or the system's, which is where an
/// app starts. The choice belongs to the device, so it outlasts a sign-out.
class ThemeModeCubit extends Cubit<ThemeModeState> {
  final ThemeModeStore themeModeStore;

  ThemeModeCubit({required this.themeModeStore}) : super(const ThemeModeState());

  /// Takes the choice the device keeps. It answers at once, so an app that calls it as it
  /// provides the cubit builds its first frame in that theme.
  void init() {
    emit(state.copyWith(themeMode: themeModeStore.read()));
  }

  /// Shows the app in [themeMode] at once and keeps the choice on the device.
  Future<void> select(ThemeMode themeMode) async {
    emit(state.copyWith(themeMode: themeMode));
    try {
      await themeModeStore.write(themeMode);
    } catch (error, stacktrace) {
      // The app stays in the theme chosen; only the next start falls back to the one kept.
      // ignore: invalid_use_of_protected_member
      Bloc.observer.onError(this, error, stacktrace);
    }
  }
}
