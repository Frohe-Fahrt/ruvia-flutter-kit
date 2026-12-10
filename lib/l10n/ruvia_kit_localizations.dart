import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:intl/intl.dart' as intl;

import 'ruvia_kit_localizations_de.dart';
import 'ruvia_kit_localizations_en.dart';

// ignore_for_file: type=lint

/// Callers can lookup localized strings with an instance of RuviaKitLocalizations
/// returned by `RuviaKitLocalizations.of(context)`.
///
/// Applications need to include `RuviaKitLocalizations.delegate()` in their app's
/// `localizationDelegates` list, and the locales they support in the app's
/// `supportedLocales` list. For example:
///
/// ```dart
/// import 'l10n/ruvia_kit_localizations.dart';
///
/// return MaterialApp(
///   localizationsDelegates: RuviaKitLocalizations.localizationsDelegates,
///   supportedLocales: RuviaKitLocalizations.supportedLocales,
///   home: MyApplicationHome(),
/// );
/// ```
///
/// ## Update pubspec.yaml
///
/// Please make sure to update your pubspec.yaml to include the following
/// packages:
///
/// ```yaml
/// dependencies:
///   # Internationalization support.
///   flutter_localizations:
///     sdk: flutter
///   intl: any # Use the pinned version from flutter_localizations
///
///   # Rest of dependencies
/// ```
///
/// ## iOS Applications
///
/// iOS applications define key application metadata, including supported
/// locales, in an Info.plist file that is built into the application bundle.
/// To configure the locales supported by your app, you’ll need to edit this
/// file.
///
/// First, open your project’s ios/Runner.xcworkspace Xcode workspace file.
/// Then, in the Project Navigator, open the Info.plist file under the Runner
/// project’s Runner folder.
///
/// Next, select the Information Property List item, select Add Item from the
/// Editor menu, then select Localizations from the pop-up menu.
///
/// Select and expand the newly-created Localizations item then, for each
/// locale your application supports, add a new item and select the locale
/// you wish to add from the pop-up menu in the Value field. This list should
/// be consistent with the languages listed in the RuviaKitLocalizations.supportedLocales
/// property.
abstract class RuviaKitLocalizations {
  RuviaKitLocalizations(String locale) : localeName = intl.Intl.canonicalizedLocale(locale.toString());

  final String localeName;

  static RuviaKitLocalizations? of(BuildContext context) {
    return Localizations.of<RuviaKitLocalizations>(context, RuviaKitLocalizations);
  }

  static const LocalizationsDelegate<RuviaKitLocalizations> delegate = _RuviaKitLocalizationsDelegate();

  /// A list of this localizations delegate along with the default localizations
  /// delegates.
  ///
  /// Returns a list of localizations delegates containing this delegate along with
  /// GlobalMaterialLocalizations.delegate, GlobalCupertinoLocalizations.delegate,
  /// and GlobalWidgetsLocalizations.delegate.
  ///
  /// Additional delegates can be added by appending to this list in
  /// MaterialApp. This list does not have to be used at all if a custom list
  /// of delegates is preferred or required.
  static const List<LocalizationsDelegate<dynamic>> localizationsDelegates = <LocalizationsDelegate<dynamic>>[
    delegate,
    GlobalMaterialLocalizations.delegate,
    GlobalCupertinoLocalizations.delegate,
    GlobalWidgetsLocalizations.delegate,
  ];

  /// A list of this localizations delegate's supported locales.
  static const List<Locale> supportedLocales = <Locale>[Locale('de'), Locale('en')];

  /// SignInScreen, email step: title
  ///
  /// In en, this message translates to:
  /// **'Sign in'**
  String get signInEmailTitle;

  /// SignInScreen, email step: what happens next
  ///
  /// In en, this message translates to:
  /// **'Enter your email address and we will send you a code to sign in.'**
  String get signInEmailIntro;

  /// SignInScreen, email step: field label
  ///
  /// In en, this message translates to:
  /// **'Email address'**
  String get signInEmailLabel;

  /// SignInScreen, email step: button
  ///
  /// In en, this message translates to:
  /// **'Send code'**
  String get signInSendCode;

  /// SignInScreen, email step: the email is empty or not an email address
  ///
  /// In en, this message translates to:
  /// **'Please enter your full email address.'**
  String get signInInvalidEmail;

  /// SignInScreen: too many codes were asked for
  ///
  /// In en, this message translates to:
  /// **'{minutes, plural, =1{You can ask for a new code in 1 minute.} other{You can ask for a new code in {minutes} minutes.}}'**
  String signInTooManyRequests(int minutes);

  /// SignInScreen: the API could not send the code
  ///
  /// In en, this message translates to:
  /// **'We could not send the email just now. Please try again in a moment.'**
  String get signInEmailNotSent;

  /// SignInScreen: the request got no answer
  ///
  /// In en, this message translates to:
  /// **'No connection. Please check your internet and try again.'**
  String get signInNoConnection;

  /// SignInScreen, email step: the session ended without signing out
  ///
  /// In en, this message translates to:
  /// **'Your session has ended. Please sign in again.'**
  String get signInSessionExpired;

  /// SignInScreen, code step: title
  ///
  /// In en, this message translates to:
  /// **'Enter code'**
  String get signInCodeTitle;

  /// SignInScreen, code step: where the code went and until when it works
  ///
  /// In en, this message translates to:
  /// **'We sent a code to {email}. It is valid until {time}.'**
  String signInCodeIntro(String email, String time);

  /// SignInScreen, code step: field label
  ///
  /// In en, this message translates to:
  /// **'Code'**
  String get signInCodeLabel;

  /// SignInScreen, code step: button
  ///
  /// In en, this message translates to:
  /// **'Sign in'**
  String get signInSubmit;

  /// SignInScreen, code step: fewer than six digits
  ///
  /// In en, this message translates to:
  /// **'Please enter all six digits.'**
  String get signInIncompleteCode;

  /// SignInScreen, code step: the API refused the code
  ///
  /// In en, this message translates to:
  /// **'This code does not match. Please enter the code from the latest email.'**
  String get signInInvalidCode;

  /// SignInScreen, code step: a new code is on its way
  ///
  /// In en, this message translates to:
  /// **'We sent you a new code.'**
  String get signInCodeResent;

  /// SignInScreen, code step: button
  ///
  /// In en, this message translates to:
  /// **'Send a new code'**
  String get signInResendCode;

  /// SignInScreen, code step: button back to the email step
  ///
  /// In en, this message translates to:
  /// **'Use a different email address'**
  String get signInChangeEmail;
}

class _RuviaKitLocalizationsDelegate extends LocalizationsDelegate<RuviaKitLocalizations> {
  const _RuviaKitLocalizationsDelegate();

  @override
  Future<RuviaKitLocalizations> load(Locale locale) {
    return SynchronousFuture<RuviaKitLocalizations>(lookupRuviaKitLocalizations(locale));
  }

  @override
  bool isSupported(Locale locale) => <String>['de', 'en'].contains(locale.languageCode);

  @override
  bool shouldReload(_RuviaKitLocalizationsDelegate old) => false;
}

RuviaKitLocalizations lookupRuviaKitLocalizations(Locale locale) {
  // Lookup logic when only language code is specified.
  switch (locale.languageCode) {
    case 'de':
      return RuviaKitLocalizationsDe();
    case 'en':
      return RuviaKitLocalizationsEn();
  }

  throw FlutterError(
    'RuviaKitLocalizations.delegate failed to load unsupported locale "$locale". This is likely '
    'an issue with the localizations generation tool. Please file an issue '
    'on GitHub with a reproducible sample app and the gen-l10n configuration '
    'that was used.',
  );
}
