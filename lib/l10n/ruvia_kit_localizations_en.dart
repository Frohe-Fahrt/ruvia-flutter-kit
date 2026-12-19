// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'ruvia_kit_localizations.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class RuviaKitLocalizationsEn extends RuviaKitLocalizations {
  RuviaKitLocalizationsEn([String locale = 'en']) : super(locale);

  @override
  String get announcementKindInformation => 'Information';

  @override
  String get announcementKindDisruption => 'Restriction';

  @override
  String get announcementKindUndefined => 'Notice';

  @override
  String announcementUntil(DateTime day, DateTime time) {
    final intl.DateFormat dayDateFormat = intl.DateFormat.Md(localeName);
    final String dayString = dayDateFormat.format(day);
    final intl.DateFormat timeDateFormat = intl.DateFormat.Hm(localeName);
    final String timeString = timeDateFormat.format(time);

    return 'Until $dayString, $timeString';
  }

  @override
  String announcementServicesUntil(String services, DateTime day, DateTime time) {
    final intl.DateFormat dayDateFormat = intl.DateFormat.Md(localeName);
    final String dayString = dayDateFormat.format(day);
    final intl.DateFormat timeDateFormat = intl.DateFormat.Hm(localeName);
    final String timeString = timeDateFormat.format(time);

    return '$services · until $dayString, $timeString';
  }

  @override
  String get announcementDismiss => 'Hide notice';

  @override
  String announcementDismissTitled(String title) {
    return 'Hide notice “$title”';
  }

  @override
  String get signInEmailTitle => 'Sign in';

  @override
  String get signInEmailIntro => 'Enter your email address and we will send you a code to sign in.';

  @override
  String get signInEmailLabel => 'Email address';

  @override
  String get signInSendCode => 'Send code';

  @override
  String get signInInvalidEmail => 'Please enter your full email address.';

  @override
  String signInTooManyRequests(int minutes) {
    final intl.NumberFormat minutesNumberFormat = intl.NumberFormat.compact(locale: localeName);
    final String minutesString = minutesNumberFormat.format(minutes);

    String _temp0 = intl.Intl.pluralLogic(
      minutes,
      locale: localeName,
      other: 'You can ask for a new code in $minutesString minutes.',
      one: 'You can ask for a new code in 1 minute.',
    );
    return '$_temp0';
  }

  @override
  String get signInEmailNotSent => 'We could not send the email just now. Please try again in a moment.';

  @override
  String get signInNoConnection => 'No connection. Please check your internet and try again.';

  @override
  String get signInSessionExpired => 'Your session has ended. Please sign in again.';

  @override
  String get signInCodeTitle => 'Enter code';

  @override
  String signInCodeIntro(String email, String time) {
    return 'We sent a code to $email. It is valid until $time.';
  }

  @override
  String get signInCodeLabel => 'Code';

  @override
  String get signInSubmit => 'Sign in';

  @override
  String get signInIncompleteCode => 'Please enter all six digits.';

  @override
  String get signInInvalidCode => 'This code does not match. Please enter the code from the latest email.';

  @override
  String get signInCodeResent => 'We sent you a new code.';

  @override
  String get signInResendCode => 'Send a new code';

  @override
  String get signInChangeEmail => 'Use a different email address';

  @override
  String get signInWayLabel => 'Sign in with';

  @override
  String get signInWayEmail => 'With email';

  @override
  String get signInWayUsername => 'With username';

  @override
  String get signInPasswordIntro => 'You get your username and password from your control centre.';

  @override
  String get signInUsernameLabel => 'Username';

  @override
  String get signInPasswordLabel => 'Password';

  @override
  String get signInShowPassword => 'Show password';

  @override
  String get signInHidePassword => 'Hide password';

  @override
  String get signInMissingUsername => 'Please enter your username.';

  @override
  String get signInMissingPassword => 'Please enter your password.';

  @override
  String get signInInvalidCredentials => 'The username or the password does not match. Mind the hyphens, as in sonnig-ahorn-27.';

  @override
  String signInPasswordLockedMinutes(int minutes) {
    final intl.NumberFormat minutesNumberFormat = intl.NumberFormat.compact(locale: localeName);
    final String minutesString = minutesNumberFormat.format(minutes);

    String _temp0 = intl.Intl.pluralLogic(
      minutes,
      locale: localeName,
      other: 'Too many attempts. Please wait $minutesString minutes, or ask the control centre for a new password.',
      one: 'Too many attempts. Please wait 1 minute, or ask the control centre for a new password.',
    );
    return '$_temp0';
  }

  @override
  String signInPasswordLockedHours(int hours) {
    final intl.NumberFormat hoursNumberFormat = intl.NumberFormat.compact(locale: localeName);
    final String hoursString = hoursNumberFormat.format(hours);

    String _temp0 = intl.Intl.pluralLogic(
      hours,
      locale: localeName,
      other: 'Too many attempts. Please wait $hoursString hours, or ask the control centre for a new password.',
      one: 'Too many attempts. Please wait 1 hour, or ask the control centre for a new password.',
    );
    return '$_temp0';
  }

  @override
  String get rolePlatformAdmin => 'Platform admin';

  @override
  String get roleAdmin => 'Admin in the dispatch centre';

  @override
  String get roleDispatcher => 'Dispatcher in the dispatch centre';

  @override
  String get roleDriver => 'Driver';

  @override
  String get roleUndefined => 'Other role';

  @override
  String get passengerNeedWheelchair => 'Wheelchair';

  @override
  String get passengerNeedWalkingAid => 'Rollator or walking aid';

  @override
  String get passengerNeedMoreTimeToBoard => 'More time to get in and out';

  @override
  String get passengerNeedHelpToBoard => 'Help to get in and out';

  @override
  String get passengerNeedAssistanceDog => 'Assistance dog';

  @override
  String get passengerNeedUndefined => 'Other support';

  @override
  String get mapZoomIn => 'Zoom in';

  @override
  String get mapZoomOut => 'Zoom out';

  @override
  String get mapAttributionShow => 'Show map credits';

  @override
  String get mapAttributionHide => 'Hide map credits';

  @override
  String get mapAttributionDataFrom => 'Data from';

  @override
  String get addressSearchNoConnection => 'No connection. Please check your internet and try again.';

  @override
  String get addressSearchUnavailable => 'The address search is not answering just now. Please try again in a moment.';

  @override
  String get addressSearchOutsideArea => 'There is no address near here.';

  @override
  String get addressSearchFailed => 'The search did not work. Please try again.';

  @override
  String get fieldLoading => 'Loading …';

  @override
  String get addressFieldSearching => 'Searching …';

  @override
  String get addressFieldNoMatch => 'No address matches. Please check the spelling, or choose the place on the map.';

  @override
  String get addressFieldSuggestions => 'Addresses found';

  @override
  String get addressFieldPickOnMap => 'Choose on the map';

  @override
  String get placePickerHint => 'Move the map until the pin points at the place.';

  @override
  String get placePickerHintWithAreas => 'Move the map until the pin points at the place. Trips start and end in the areas marked.';

  @override
  String get placePickerLookingUp => 'Looking up the address …';

  @override
  String get placePickerTake => 'Take this place';

  @override
  String get placePickerClose => 'Close';

  @override
  String get placePickerZoomIn => 'Zoom in closer to choose a place.';

  @override
  String get shellNavigation => 'Main navigation';

  @override
  String get themeModeTitle => 'Appearance';

  @override
  String get themeModeLight => 'Light';

  @override
  String get themeModeDark => 'Dark';

  @override
  String get themeModeSystem => 'System';

  @override
  String get themeModeSystemHint => 'With “System” the app follows your device: light or dark, as your device is set.';

  @override
  String get pickerApply => 'Apply';

  @override
  String get pickerClose => 'Close';

  @override
  String get pickerTimeHint => 'Choose a time';

  @override
  String get pickerDateHint => 'Choose a day';

  @override
  String pickerClear(String label) {
    return 'Empty $label';
  }

  @override
  String get pickerTimeTypedHint => 'Type a time, such as 14:30';

  @override
  String get pickerToday => 'Today';

  @override
  String get pickerTomorrow => 'Tomorrow';

  @override
  String get pickerDayAfterTomorrow => 'Day after';

  @override
  String get legalTextImprint => 'Imprint';

  @override
  String get legalTextPrivacyNotice => 'Privacy notice';

  @override
  String get legalTextConditionsOfCarriage => 'Conditions of carriage';

  @override
  String get legalTextAccessibilityStatement => 'Accessibility statement';

  @override
  String get legalTextUndefined => 'Legal text';

  @override
  String get legalLinksLabel => 'Legal';

  @override
  String legalTextVersion(int version, String date) {
    return 'Version $version of $date';
  }

  @override
  String get legalTextBack => 'Back';

  @override
  String get legalTextNotPublished => 'This text has not been published yet.';

  @override
  String get legalTextOnOwnPage => 'This text is on a page of its own.';

  @override
  String get legalTextOpenPage => 'Open the page';

  @override
  String get stopPlaceKindStop => 'Stop';

  @override
  String get stopPlaceKindVirtualStop => 'Virtual stop';

  @override
  String get stopPlaceKindUndefined => 'Stop';

  @override
  String stopPlaceDetail(String kind, String walk) {
    return '$kind · $walk';
  }

  @override
  String walk(String distance, int minutes) {
    final intl.NumberFormat minutesNumberFormat = intl.NumberFormat.compact(locale: localeName);
    final String minutesString = minutesNumberFormat.format(minutes);

    return '$distance, $minutesString min walk';
  }

  @override
  String walkMetres(int metres) {
    final intl.NumberFormat metresNumberFormat = intl.NumberFormat.decimalPattern(localeName);
    final String metresString = metresNumberFormat.format(metres);

    return '$metresString m';
  }

  @override
  String walkKilometres(double kilometres) {
    final intl.NumberFormat kilometresNumberFormat = intl.NumberFormat.decimalPattern(localeName);
    final String kilometresString = kilometresNumberFormat.format(kilometres);

    return '$kilometresString km';
  }

  @override
  String starsOfFive(int stars) {
    return '$stars of 5 stars';
  }
}
