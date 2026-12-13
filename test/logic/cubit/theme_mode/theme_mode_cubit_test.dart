import "package:bloc/bloc.dart";
import "package:flutter/material.dart";
import "package:flutter_test/flutter_test.dart";
import "package:mocktail/mocktail.dart";
import "package:ruvia_kit/ruvia_kit.dart";
import "package:shared_preferences/shared_preferences.dart";

import "../../../helpers/recording_bloc_observer.dart";

class MockThemeModeStore extends Mock implements ThemeModeStore {}

void main() {
  late ThemeModeStore store;
  late ThemeModeCubit cubit;

  setUpAll(() => registerFallbackValue(ThemeMode.system));

  setUp(() async {
    SharedPreferences.setMockInitialValues({"ruvia_theme_mode": "dark"});
    store = await ThemeModeStore.open();
    cubit = ThemeModeCubit(themeModeStore: store);
  });

  tearDown(() => cubit.close());

  RecordingBlocObserver recordErrors() {
    final observer = RecordingBlocObserver();
    final previousObserver = Bloc.observer;
    Bloc.observer = observer;
    addTearDown(() => Bloc.observer = previousObserver);
    return observer;
  }

  test("starts with the system's theme", () {
    expect(cubit.state, const ThemeModeState());
    expect(cubit.state.themeMode, ThemeMode.system);
  });

  group("init", () {
    test("takes the theme kept on the device at once", () {
      cubit.init();

      expect(cubit.state.themeMode, ThemeMode.dark);
    });
  });

  group("select", () {
    test("shows the theme chosen and keeps it for the next start", () async {
      cubit.init();

      await cubit.select(ThemeMode.light);

      expect(cubit.state.themeMode, ThemeMode.light);
      expect((await ThemeModeStore.open()).read(), ThemeMode.light);
    });

    test("shows the theme chosen before the device has kept it", () async {
      final pending = cubit.select(ThemeMode.light);

      expect(cubit.state.themeMode, ThemeMode.light);
      await pending;
    });

    test("stays in the theme chosen and forwards the error when the device cannot keep it", () async {
      final failingStore = MockThemeModeStore();
      when(() => failingStore.write(any())).thenThrow(Exception("storage full"));
      final failingCubit = ThemeModeCubit(themeModeStore: failingStore);
      addTearDown(failingCubit.close);
      final observer = recordErrors();

      await failingCubit.select(ThemeMode.dark);

      expect(failingCubit.state.themeMode, ThemeMode.dark);
      expect(observer.errors, hasLength(1));
    });
  });
}
