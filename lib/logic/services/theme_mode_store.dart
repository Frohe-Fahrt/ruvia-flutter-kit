import "package:flutter/material.dart";
import "package:shared_preferences/shared_preferences.dart";

/// Keeps the theme the user chose on the device: light, dark or the system's. [open]
/// loads what the device keeps before the app runs, so [read] answers at once and the
/// app's first frame is already in the chosen theme.
class ThemeModeStore {
  static const String key = "ruvia_theme_mode";

  /// What the device keeps; null where it keeps nothing, and the app then follows the
  /// system.
  final SharedPreferences? preferences;

  const ThemeModeStore(this.preferences);

  /// Loads what the device keeps, once, after the Flutter binding is initialised.
  static Future<ThemeModeStore> open() async {
    try {
      return ThemeModeStore(await SharedPreferences.getInstance());
    } catch (_) {
      // A browser that keeps nothing, such as one that blocks storage, still runs the app.
      return const ThemeModeStore(null);
    }
  }

  /// The theme chosen; the system's when none is kept or the value kept is unknown.
  ThemeMode read() {
    final value = preferences?.getString(key);
    return ThemeMode.values.firstWhere((themeMode) => themeMode.name == value, orElse: () => ThemeMode.system);
  }

  Future<void> write(ThemeMode themeMode) async {
    await preferences?.setString(key, themeMode.name);
  }
}
