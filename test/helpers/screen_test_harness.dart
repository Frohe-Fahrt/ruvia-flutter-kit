import "package:flutter/material.dart";
import "package:flutter_localizations/flutter_localizations.dart";
import "package:flutter_test/flutter_test.dart";
import "package:ruvia_kit/ruvia_kit.dart";

/// Pumps [child] in a localized app with the RUVIA theme, German unless [locale] says
/// otherwise.
Future<void> pumpLocalizedScreen(WidgetTester tester, Widget child, {ThemeData? theme, Locale locale = const Locale("de")}) async {
  await tester.pumpWidget(
    MaterialApp(
      theme: theme ?? RuviaTheme.light,
      locale: locale,
      supportedLocales: RuviaKitLocalizations.supportedLocales,
      localizationsDelegates: const [
        RuviaKitLocalizations.delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      home: child,
    ),
  );
}

/// Pumps [child] on a page of the theme, for components.
Future<void> pumpComponent(WidgetTester tester, Widget child, {ThemeData? theme}) {
  return pumpLocalizedScreen(
    tester,
    Scaffold(body: Center(child: child)),
    theme: theme,
  );
}
