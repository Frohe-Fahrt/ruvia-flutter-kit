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

  /// AnnouncementKind: news, such as a new stop
  ///
  /// In en, this message translates to:
  /// **'Information'**
  String get announcementKindInformation;

  /// AnnouncementKind: a restriction of the service, such as icy roads
  ///
  /// In en, this message translates to:
  /// **'Restriction'**
  String get announcementKindDisruption;

  /// AnnouncementKind: a kind this app does not know yet
  ///
  /// In en, this message translates to:
  /// **'Notice'**
  String get announcementKindUndefined;

  /// RuviaAnnouncementBanner: until when an announcement about every service shows
  ///
  /// In en, this message translates to:
  /// **'Until {day}, {time}'**
  String announcementUntil(DateTime day, DateTime time);

  /// RuviaAnnouncementBanner: the services an announcement is about, and until when it shows
  ///
  /// In en, this message translates to:
  /// **'{services} · until {day}, {time}'**
  String announcementServicesUntil(String services, DateTime day, DateTime time);

  /// RuviaAnnouncementBanner: button that hides the announcement
  ///
  /// In en, this message translates to:
  /// **'Hide notice'**
  String get announcementDismiss;

  /// RuviaAnnouncementBanner: what a screen reader says for the button that hides the announcement
  ///
  /// In en, this message translates to:
  /// **'Hide notice “{title}”'**
  String announcementDismissTitled(String title);

  /// LoginScreen: title
  ///
  /// In en, this message translates to:
  /// **'Sign in'**
  String get signInEmailTitle;

  /// LoginScreen: what happens next
  ///
  /// In en, this message translates to:
  /// **'Enter your email address and we will send you a code to sign in.'**
  String get signInEmailIntro;

  /// LoginScreen: field label
  ///
  /// In en, this message translates to:
  /// **'Email address'**
  String get signInEmailLabel;

  /// LoginScreen: button
  ///
  /// In en, this message translates to:
  /// **'Send code'**
  String get signInSendCode;

  /// LoginScreen: the email is empty or not an email address
  ///
  /// In en, this message translates to:
  /// **'Please enter your full email address.'**
  String get signInInvalidEmail;

  /// LoginScreen and OneTimePasswordScreen: too many codes were asked for
  ///
  /// In en, this message translates to:
  /// **'{minutes, plural, =1{You can ask for a new code in 1 minute.} other{You can ask for a new code in {minutes} minutes.}}'**
  String signInTooManyRequests(int minutes);

  /// LoginScreen and OneTimePasswordScreen: the API could not send the code
  ///
  /// In en, this message translates to:
  /// **'We could not send the email just now. Please try again in a moment.'**
  String get signInEmailNotSent;

  /// LoginScreen and OneTimePasswordScreen: the request got no answer
  ///
  /// In en, this message translates to:
  /// **'No connection. Please check your internet and try again.'**
  String get signInNoConnection;

  /// LoginScreen: the session ended without signing out
  ///
  /// In en, this message translates to:
  /// **'Your session has ended. Please sign in again.'**
  String get signInSessionExpired;

  /// OneTimePasswordScreen: title
  ///
  /// In en, this message translates to:
  /// **'Enter code'**
  String get signInCodeTitle;

  /// OneTimePasswordScreen: where the code went and until when it works
  ///
  /// In en, this message translates to:
  /// **'We sent a code to {email}. It is valid until {time}.'**
  String signInCodeIntro(String email, String time);

  /// OneTimePasswordScreen: field label
  ///
  /// In en, this message translates to:
  /// **'Code'**
  String get signInCodeLabel;

  /// OneTimePasswordScreen: button
  ///
  /// In en, this message translates to:
  /// **'Sign in'**
  String get signInSubmit;

  /// OneTimePasswordScreen: fewer than six digits
  ///
  /// In en, this message translates to:
  /// **'Please enter all six digits.'**
  String get signInIncompleteCode;

  /// OneTimePasswordScreen: the API refused the code
  ///
  /// In en, this message translates to:
  /// **'This code does not match. Please enter the code from the latest email.'**
  String get signInInvalidCode;

  /// OneTimePasswordScreen: a new code is on its way
  ///
  /// In en, this message translates to:
  /// **'We sent you a new code.'**
  String get signInCodeResent;

  /// OneTimePasswordScreen: button
  ///
  /// In en, this message translates to:
  /// **'Send a new code'**
  String get signInResendCode;

  /// OneTimePasswordScreen: button back to the LoginScreen
  ///
  /// In en, this message translates to:
  /// **'Use a different email address'**
  String get signInChangeEmail;

  /// LoginScreen: what the choice between email and username is about, for a screen reader
  ///
  /// In en, this message translates to:
  /// **'Sign in with'**
  String get signInWayLabel;

  /// LoginScreen: the choice to sign in with a code by email
  ///
  /// In en, this message translates to:
  /// **'With email'**
  String get signInWayEmail;

  /// LoginScreen: the choice to sign in with a username and a password
  ///
  /// In en, this message translates to:
  /// **'With username'**
  String get signInWayUsername;

  /// LoginScreen, with username: where the username and the password come from
  ///
  /// In en, this message translates to:
  /// **'You get your username and password from your control centre.'**
  String get signInPasswordIntro;

  /// LoginScreen, with username: field label
  ///
  /// In en, this message translates to:
  /// **'Username'**
  String get signInUsernameLabel;

  /// LoginScreen, with username: field label
  ///
  /// In en, this message translates to:
  /// **'Password'**
  String get signInPasswordLabel;

  /// LoginScreen, with username: button that shows the password as typed
  ///
  /// In en, this message translates to:
  /// **'Show password'**
  String get signInShowPassword;

  /// LoginScreen, with username: button that hides the password again
  ///
  /// In en, this message translates to:
  /// **'Hide password'**
  String get signInHidePassword;

  /// LoginScreen, with username: the username is empty
  ///
  /// In en, this message translates to:
  /// **'Please enter your username.'**
  String get signInMissingUsername;

  /// LoginScreen, with username: the password is empty
  ///
  /// In en, this message translates to:
  /// **'Please enter your password.'**
  String get signInMissingPassword;

  /// LoginScreen, with username: the API refused the username or the password; the example is a password of the kind the control centre gives
  ///
  /// In en, this message translates to:
  /// **'The username or the password does not match. Mind the hyphens, as in sonnig-ahorn-27.'**
  String get signInInvalidCredentials;

  /// LoginScreen, with username: too many wrong passwords locked the username for up to an hour
  ///
  /// In en, this message translates to:
  /// **'{minutes, plural, =1{Too many attempts. Please wait 1 minute, or ask the control centre for a new password.} other{Too many attempts. Please wait {minutes} minutes, or ask the control centre for a new password.}}'**
  String signInPasswordLockedMinutes(int minutes);

  /// LoginScreen, with username: too many wrong passwords locked the username for more than an hour
  ///
  /// In en, this message translates to:
  /// **'{hours, plural, =1{Too many attempts. Please wait 1 hour, or ask the control centre for a new password.} other{Too many attempts. Please wait {hours} hours, or ask the control centre for a new password.}}'**
  String signInPasswordLockedHours(int hours);

  /// Role: runs the RUVIA platform
  ///
  /// In en, this message translates to:
  /// **'Platform admin'**
  String get rolePlatformAdmin;

  /// Role: sets the installation up and may do all a dispatcher may
  ///
  /// In en, this message translates to:
  /// **'Admin in the dispatch centre'**
  String get roleAdmin;

  /// Role: dispatches the service in the dispatch centre
  ///
  /// In en, this message translates to:
  /// **'Dispatcher in the dispatch centre'**
  String get roleDispatcher;

  /// Role: drives the vehicles
  ///
  /// In en, this message translates to:
  /// **'Driver'**
  String get roleDriver;

  /// Role: one this version of the app does not know yet
  ///
  /// In en, this message translates to:
  /// **'Other role'**
  String get roleUndefined;

  /// PassengerNeed: they ride in their wheelchair
  ///
  /// In en, this message translates to:
  /// **'Wheelchair'**
  String get passengerNeedWheelchair;

  /// PassengerNeed: they walk with a rollator or another walking aid
  ///
  /// In en, this message translates to:
  /// **'Rollator or walking aid'**
  String get passengerNeedWalkingAid;

  /// PassengerNeed: they need more time to get in and out
  ///
  /// In en, this message translates to:
  /// **'More time to get in and out'**
  String get passengerNeedMoreTimeToBoard;

  /// PassengerNeed: they need the driver's help to get in and out
  ///
  /// In en, this message translates to:
  /// **'Help to get in and out'**
  String get passengerNeedHelpToBoard;

  /// PassengerNeed: an assistance dog rides with them
  ///
  /// In en, this message translates to:
  /// **'Assistance dog'**
  String get passengerNeedAssistanceDog;

  /// PassengerNeed: a need this app does not know yet
  ///
  /// In en, this message translates to:
  /// **'Other support'**
  String get passengerNeedUndefined;

  /// Map: the button that zooms in
  ///
  /// In en, this message translates to:
  /// **'Zoom in'**
  String get mapZoomIn;

  /// Map: the button that zooms out
  ///
  /// In en, this message translates to:
  /// **'Zoom out'**
  String get mapZoomOut;

  /// Map: the (i) button in the bottom right corner that shows where the map comes from
  ///
  /// In en, this message translates to:
  /// **'Show map credits'**
  String get mapAttributionShow;

  /// Map: the (i) button that folds the map credits away again
  ///
  /// In en, this message translates to:
  /// **'Hide map credits'**
  String get mapAttributionHide;

  /// Map credits: before the name of the map data, as in 'Data from OpenStreetMap'
  ///
  /// In en, this message translates to:
  /// **'Data from'**
  String get mapAttributionDataFrom;

  /// Address search: the lookup got no answer
  ///
  /// In en, this message translates to:
  /// **'No connection. Please check your internet and try again.'**
  String get addressSearchNoConnection;

  /// Address search: the service behind the API did not answer
  ///
  /// In en, this message translates to:
  /// **'The address search is not answering just now. Please try again in a moment.'**
  String get addressSearchUnavailable;

  /// PlacePicker: no address near the pin
  ///
  /// In en, this message translates to:
  /// **'There is no address near here.'**
  String get addressSearchOutsideArea;

  /// Address search: the API refused the lookup
  ///
  /// In en, this message translates to:
  /// **'The search did not work. Please try again.'**
  String get addressSearchFailed;

  /// Field: the spinner at the end of a field while what it asked for loads, for a screen reader
  ///
  /// In en, this message translates to:
  /// **'Loading …'**
  String get fieldLoading;

  /// AddressField: under the field while the API is asked
  ///
  /// In en, this message translates to:
  /// **'Searching …'**
  String get addressFieldSearching;

  /// AddressField: the API found nothing
  ///
  /// In en, this message translates to:
  /// **'No address matches. Please check the spelling, or choose the place on the map.'**
  String get addressFieldNoMatch;

  /// AddressField: what a screen reader says for the list of suggestions
  ///
  /// In en, this message translates to:
  /// **'Addresses found'**
  String get addressFieldSuggestions;

  /// AddressField: button that opens the PlacePicker
  ///
  /// In en, this message translates to:
  /// **'Choose on the map'**
  String get addressFieldPickOnMap;

  /// PlacePicker: what to do, above the address under the pin
  ///
  /// In en, this message translates to:
  /// **'Move the map until the pin points at the place.'**
  String get placePickerHint;

  /// PlacePicker: what to do, above the address under the pin, when the map draws areas
  ///
  /// In en, this message translates to:
  /// **'Move the map until the pin points at the place. Trips start and end in the areas marked.'**
  String get placePickerHintWithAreas;

  /// PlacePicker: while the address under the pin is looked up
  ///
  /// In en, this message translates to:
  /// **'Looking up the address …'**
  String get placePickerLookingUp;

  /// PlacePicker: button that takes the address under the pin
  ///
  /// In en, this message translates to:
  /// **'Take this place'**
  String get placePickerTake;

  /// PlacePicker: button that closes it without a place
  ///
  /// In en, this message translates to:
  /// **'Close'**
  String get placePickerClose;

  /// PlacePicker: the map shows too much for one address
  ///
  /// In en, this message translates to:
  /// **'Zoom in closer to choose a place.'**
  String get placePickerZoomIn;

  /// AppShell: what a screen reader calls the navigation in the bar on top
  ///
  /// In en, this message translates to:
  /// **'Main navigation'**
  String get shellNavigation;

  /// ThemeModeChoice: heading above the choice of light, dark or the system's theme
  ///
  /// In en, this message translates to:
  /// **'Appearance'**
  String get themeModeTitle;

  /// ThemeModeChoice: the light theme
  ///
  /// In en, this message translates to:
  /// **'Light'**
  String get themeModeLight;

  /// ThemeModeChoice: the dark theme
  ///
  /// In en, this message translates to:
  /// **'Dark'**
  String get themeModeDark;

  /// ThemeModeChoice: the theme of the device or browser
  ///
  /// In en, this message translates to:
  /// **'System'**
  String get themeModeSystem;

  /// ThemeModeChoice: under the choice, what System means
  ///
  /// In en, this message translates to:
  /// **'With “System” the app follows your device: light or dark, as your device is set.'**
  String get themeModeSystemHint;

  /// RuviaWheelSheet: button that takes the time or day the wheel shows
  ///
  /// In en, this message translates to:
  /// **'Apply'**
  String get pickerApply;

  /// RuviaWheelSheet: button that closes the sheet and changes nothing
  ///
  /// In en, this message translates to:
  /// **'Close'**
  String get pickerClose;

  /// RuviaTimeField: in the empty field
  ///
  /// In en, this message translates to:
  /// **'Choose a time'**
  String get pickerTimeHint;

  /// RuviaDateField: in the empty field
  ///
  /// In en, this message translates to:
  /// **'Choose a day'**
  String get pickerDateHint;

  /// RuviaTimeField and RuviaDateField: button that empties an optional field, for a screen reader and as tooltip
  ///
  /// In en, this message translates to:
  /// **'Empty {label}'**
  String pickerClear(String label);

  /// RuviaTimeField, typed: for a screen reader, how a time is typed into the empty field, which shows --:--
  ///
  /// In en, this message translates to:
  /// **'Type a time, such as 14:30'**
  String get pickerTimeTypedHint;

  /// RuviaDateField with quick days: button that takes today
  ///
  /// In en, this message translates to:
  /// **'Today'**
  String get pickerToday;

  /// RuviaDateField with quick days: button that takes tomorrow
  ///
  /// In en, this message translates to:
  /// **'Tomorrow'**
  String get pickerTomorrow;

  /// RuviaDateField with quick days: button that takes the day after tomorrow; short, as the three buttons share one row
  ///
  /// In en, this message translates to:
  /// **'Day after'**
  String get pickerDayAfterTomorrow;

  /// LegalTextKind: the imprint, who runs the service
  ///
  /// In en, this message translates to:
  /// **'Imprint'**
  String get legalTextImprint;

  /// LegalTextKind: how personal data is handled
  ///
  /// In en, this message translates to:
  /// **'Privacy notice'**
  String get legalTextPrivacyNotice;

  /// LegalTextKind: the conditions under which passengers ride
  ///
  /// In en, this message translates to:
  /// **'Conditions of carriage'**
  String get legalTextConditionsOfCarriage;

  /// LegalTextKind: how accessible the apps are
  ///
  /// In en, this message translates to:
  /// **'Accessibility statement'**
  String get legalTextAccessibilityStatement;

  /// LegalTextKind: a kind the kit does not know
  ///
  /// In en, this message translates to:
  /// **'Legal text'**
  String get legalTextUndefined;

  /// RuviaLegalLinks: what a screen reader calls the row of links
  ///
  /// In en, this message translates to:
  /// **'Legal'**
  String get legalLinksLabel;

  /// RuviaLegalTextScreen: under the title, the version shown and the day it was published
  ///
  /// In en, this message translates to:
  /// **'Version {version} of {date}'**
  String legalTextVersion(int version, String date);

  /// RuviaLegalTextScreen: link back to the page before
  ///
  /// In en, this message translates to:
  /// **'Back'**
  String get legalTextBack;

  /// RuviaLegalTextScreen: the installation has not published this kind
  ///
  /// In en, this message translates to:
  /// **'This text has not been published yet.'**
  String get legalTextNotPublished;

  /// RuviaLegalTextScreen: the text was published as a link
  ///
  /// In en, this message translates to:
  /// **'This text is on a page of its own.'**
  String get legalTextOnOwnPage;

  /// RuviaLegalTextScreen: button that opens the page the text is on
  ///
  /// In en, this message translates to:
  /// **'Open the page'**
  String get legalTextOpenPage;

  /// StopPlaceKind: a stop with a sign
  ///
  /// In en, this message translates to:
  /// **'Stop'**
  String get stopPlaceKindStop;

  /// StopPlaceKind: a place to stop without a sign, such as a street corner
  ///
  /// In en, this message translates to:
  /// **'Virtual stop'**
  String get stopPlaceKindVirtualStop;

  /// StopPlaceKind: a kind this app does not know yet
  ///
  /// In en, this message translates to:
  /// **'Stop'**
  String get stopPlaceKindUndefined;

  /// RuviaStopPlaceChoice: below a stop place's name, its kind and the walk to it
  ///
  /// In en, this message translates to:
  /// **'{kind} · {walk}'**
  String stopPlaceDetail(String kind, String walk);

  /// RuviaWalk: the walk to a stop place, its length and its time
  ///
  /// In en, this message translates to:
  /// **'{distance}, {minutes} min walk'**
  String walk(String distance, int minutes);

  /// RuviaWalk: the length of a walk under a kilometre
  ///
  /// In en, this message translates to:
  /// **'{metres} m'**
  String walkMetres(int metres);

  /// RuviaWalk: the length of a walk from a kilometre on, to a tenth
  ///
  /// In en, this message translates to:
  /// **'{kilometres} km'**
  String walkKilometres(double kilometres);

  /// RuviaStars, RuviaStarChoice: a rating's stars as a screen reader hears them, and below the choice
  ///
  /// In en, this message translates to:
  /// **'{stars} of 5 stars'**
  String starsOfFive(int stars);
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
