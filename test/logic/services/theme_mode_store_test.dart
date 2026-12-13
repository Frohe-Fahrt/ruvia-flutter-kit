import "package:flutter/material.dart";
import "package:flutter_test/flutter_test.dart";
import "package:ruvia_kit/ruvia_kit.dart";
import "package:shared_preferences/shared_preferences.dart";

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  group("read", () {
    test("follows the system when nothing is kept", () async {
      final store = await ThemeModeStore.open();

      expect(store.read(), ThemeMode.system);
    });

    test("returns the theme kept on the device", () async {
      SharedPreferences.setMockInitialValues({"ruvia_theme_mode": "dark"});

      final store = await ThemeModeStore.open();

      expect(store.read(), ThemeMode.dark);
    });

    test("follows the system when the value kept is unknown", () async {
      SharedPreferences.setMockInitialValues({"ruvia_theme_mode": "sepia"});

      final store = await ThemeModeStore.open();

      expect(store.read(), ThemeMode.system);
    });

    test("follows the system on a device that keeps nothing", () {
      expect(const ThemeModeStore(null).read(), ThemeMode.system);
    });
  });

  group("write", () {
    test("keeps the theme for the next start", () async {
      final store = await ThemeModeStore.open();

      await store.write(ThemeMode.light);

      expect((await ThemeModeStore.open()).read(), ThemeMode.light);
      expect((await SharedPreferences.getInstance()).getString("ruvia_theme_mode"), "light");
    });

    test("keeps the system's theme as a choice of its own", () async {
      SharedPreferences.setMockInitialValues({"ruvia_theme_mode": "dark"});
      final store = await ThemeModeStore.open();

      await store.write(ThemeMode.system);

      expect((await ThemeModeStore.open()).read(), ThemeMode.system);
    });

    test("does nothing on a device that keeps nothing", () async {
      const store = ThemeModeStore(null);

      await store.write(ThemeMode.dark);

      expect(store.read(), ThemeMode.system);
    });
  });
}
