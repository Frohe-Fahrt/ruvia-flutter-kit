import "package:flutter/foundation.dart";
import "package:flutter/material.dart";
import "package:ruvia_kit/config/palette.dart";
import "package:ruvia_kit/config/ruvia_colors.dart";
import "package:ruvia_kit/config/ruvia_dimensions.dart";
import "package:ruvia_kit/config/ruvia_fonts.dart";
import "package:ruvia_kit/config/ruvia_text_styles.dart";
import "package:ruvia_kit/presentation/components/ruvia_focus_ring.dart";

/// The RUVIA theme, built from the design tokens. Light is the default.
final ThemeData themeData = ruviaThemeData();

/// The dark RUVIA theme, for an app that offers dark mode.
final ThemeData darkThemeData = ruviaThemeData(brightness: Brightness.dark);

/// The RUVIA theme in [brightness], for the browser when [web] is true, as it is when the
/// app runs there: a click shows no ripple and a new page shows at once, as on a web
/// page, where on a phone a tap ripples and a page slides or zooms in. Hover and the
/// pressed state stay.
ThemeData ruviaThemeData({Brightness brightness = Brightness.light, bool web = kIsWeb}) {
  return switch (brightness) {
    Brightness.light => _themeData(RuviaColors.light, brightness, onError: Palette.fieldLight, web: web),
    Brightness.dark => _themeData(RuviaColors.dark, brightness, onError: Palette.navy, web: web),
  };
}

ThemeData _themeData(RuviaColors colors, Brightness brightness, {required Color onError, required bool web}) {
  final textTheme = _textTheme(colors.ink);

  return ThemeData(
    useMaterial3: true,
    brightness: brightness,
    colorScheme: ColorScheme(
      brightness: brightness,
      primary: colors.primary,
      onPrimary: colors.onPrimary,
      secondary: colors.mint,
      onSecondary: colors.navy,
      error: colors.error,
      onError: onError,
      surface: colors.surface,
      onSurface: colors.ink,
      onSurfaceVariant: colors.inkMuted,
      surfaceContainerHighest: colors.track,
      outline: colors.lineStrong,
      outlineVariant: colors.line,
      scrim: colors.scrim,
    ),
    scaffoldBackgroundColor: colors.bg,
    fontFamily: RuviaFonts.regular,
    textTheme: textTheme,
    iconTheme: IconThemeData(color: colors.ink, size: RuviaSize.icon),
    dividerTheme: DividerThemeData(color: colors.line, thickness: 1, space: 1),
    progressIndicatorTheme: ProgressIndicatorThemeData(color: colors.primary),
    textSelectionTheme: TextSelectionThemeData(cursorColor: colors.primary),
    appBarTheme: AppBarTheme(
      backgroundColor: colors.surface,
      foregroundColor: colors.ink,
      elevation: 0,
      scrolledUnderElevation: 0,
      centerTitle: true,
      titleTextStyle: textTheme.titleLarge,
    ),
    inputDecorationTheme: _inputDecorationTheme(colors, textTheme),
    // From the theme as it is when a sheet builds, so an open sheet follows light and dark.
    bottomSheetTheme: BottomSheetThemeData(backgroundColor: colors.surface, modalBackgroundColor: colors.surface),
    // The keyboard's focus rings each Material button on its own edge; RuviaButton
    // draws its ring 2 px off, as a ring on a filled button's edge would not show.
    iconButtonTheme: IconButtonThemeData(style: ButtonStyle(side: RuviaFocusRing.side(colors))),
    textButtonTheme: TextButtonThemeData(style: ButtonStyle(side: RuviaFocusRing.side(colors))),
    elevatedButtonTheme: ElevatedButtonThemeData(style: ButtonStyle(side: RuviaFocusRing.side(colors))),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: ButtonStyle(
        side: WidgetStateBorderSide.resolveWith(
          (states) => states.contains(WidgetState.disabled)
              ? BorderSide(color: colors.line)
              : RuviaFocusRing.side(colors, otherwise: BorderSide(color: colors.lineStrong)).resolve(states),
        ),
      ),
    ),
    splashFactory: web ? NoSplash.splashFactory : null,
    pageTransitionsTheme: web ? _instantPageTransitions : null,
    extensions: [colors, RuviaTextStyles.withColor(colors.ink)],
  );
}

final PageTransitionsTheme _instantPageTransitions = PageTransitionsTheme(
  builders: {for (final platform in TargetPlatform.values) platform: const _InstantPageTransitionsBuilder()},
);

class _InstantPageTransitionsBuilder extends PageTransitionsBuilder {
  const _InstantPageTransitionsBuilder();

  @override
  Duration get transitionDuration => Duration.zero;

  @override
  Widget buildTransitions<T>(PageRoute<T> route, BuildContext context, Animation<double> animation, Animation<double> secondaryAnimation, Widget child) {
    return child;
  }
}

TextTheme _textTheme(Color ink) {
  return TextTheme(
    displaySmall: TextStyle(fontFamily: RuviaFonts.bold, fontSize: 40, height: 48 / 40, letterSpacing: -0.8, color: ink),
    headlineSmall: TextStyle(fontFamily: RuviaFonts.bold, fontSize: 28, height: 36 / 28, letterSpacing: -0.4, color: ink),
    titleLarge: TextStyle(fontFamily: RuviaFonts.semiBold, fontSize: 20, height: 28 / 20, color: ink),
    titleMedium: TextStyle(fontFamily: RuviaFonts.semiBold, fontSize: 16, height: 24 / 16, color: ink),
    bodyLarge: TextStyle(fontFamily: RuviaFonts.regular, fontSize: 16, height: 24 / 16, color: ink),
    bodyMedium: TextStyle(fontFamily: RuviaFonts.regular, fontSize: 14, height: 22 / 14, color: ink),
    labelLarge: TextStyle(fontFamily: RuviaFonts.medium, fontSize: 14, height: 20 / 14, letterSpacing: 0.1, color: ink),
    bodySmall: TextStyle(fontFamily: RuviaFonts.regular, fontSize: 12, height: 16 / 12, color: ink),
  );
}

InputDecorationTheme _inputDecorationTheme(RuviaColors colors, TextTheme textTheme) {
  OutlineInputBorder border(Color color, double width) {
    return OutlineInputBorder(
      borderRadius: BorderRadius.circular(RuviaRadius.md),
      borderSide: BorderSide(color: color, width: width),
    );
  }

  return InputDecorationTheme(
    filled: true,
    fillColor: colors.field,
    isDense: true,
    contentPadding: const EdgeInsets.symmetric(horizontal: RuviaSpacing.space4, vertical: RuviaSpacing.space3),
    border: border(colors.lineStrong, 1),
    enabledBorder: border(colors.lineStrong, 1),
    disabledBorder: border(colors.line, 1),
    focusedBorder: border(colors.primary, 2),
    errorBorder: border(colors.error, 1),
    focusedErrorBorder: border(colors.error, 2),
    hintStyle: textTheme.bodyLarge?.copyWith(color: colors.inkMuted),
    helperStyle: textTheme.bodySmall?.copyWith(color: colors.inkMuted),
    errorStyle: textTheme.bodySmall?.copyWith(color: colors.errorText),
    errorMaxLines: 3,
    prefixIconColor: colors.inkMuted,
    prefixIconConstraints: const BoxConstraints(minWidth: RuviaSize.control, minHeight: RuviaSize.iconSmall),
  );
}
