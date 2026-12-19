// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'ruvia_kit_localizations.dart';

// ignore_for_file: type=lint

/// The translations for German (`de`).
class RuviaKitLocalizationsDe extends RuviaKitLocalizations {
  RuviaKitLocalizationsDe([String locale = 'de']) : super(locale);

  @override
  String get announcementKindInformation => 'Information';

  @override
  String get announcementKindDisruption => 'Einschränkung';

  @override
  String get announcementKindUndefined => 'Hinweis';

  @override
  String announcementUntil(DateTime day, DateTime time) {
    final intl.DateFormat dayDateFormat = intl.DateFormat.Md(localeName);
    final String dayString = dayDateFormat.format(day);
    final intl.DateFormat timeDateFormat = intl.DateFormat.Hm(localeName);
    final String timeString = timeDateFormat.format(time);

    return 'Bis $dayString, $timeString Uhr';
  }

  @override
  String announcementServicesUntil(String services, DateTime day, DateTime time) {
    final intl.DateFormat dayDateFormat = intl.DateFormat.Md(localeName);
    final String dayString = dayDateFormat.format(day);
    final intl.DateFormat timeDateFormat = intl.DateFormat.Hm(localeName);
    final String timeString = timeDateFormat.format(time);

    return '$services · bis $dayString, $timeString Uhr';
  }

  @override
  String get announcementDismiss => 'Hinweis ausblenden';

  @override
  String announcementDismissTitled(String title) {
    return 'Hinweis „$title“ ausblenden';
  }

  @override
  String get signInEmailTitle => 'Anmelden';

  @override
  String get signInEmailIntro => 'Geben Sie Ihre E-Mail-Adresse ein. Wir schicken Ihnen einen Code zum Anmelden.';

  @override
  String get signInEmailLabel => 'E-Mail-Adresse';

  @override
  String get signInSendCode => 'Code senden';

  @override
  String get signInInvalidEmail => 'Bitte die vollständige E-Mail-Adresse eingeben.';

  @override
  String signInTooManyRequests(int minutes) {
    final intl.NumberFormat minutesNumberFormat = intl.NumberFormat.compact(locale: localeName);
    final String minutesString = minutesNumberFormat.format(minutes);

    String _temp0 = intl.Intl.pluralLogic(
      minutes,
      locale: localeName,
      other: 'Sie können in $minutesString Minuten einen neuen Code anfordern.',
      one: 'Sie können in 1 Minute einen neuen Code anfordern.',
    );
    return '$_temp0';
  }

  @override
  String get signInEmailNotSent => 'Wir konnten die E-Mail gerade nicht senden. Bitte versuchen Sie es gleich noch einmal.';

  @override
  String get signInNoConnection => 'Keine Verbindung. Bitte prüfen Sie Ihr Internet und versuchen Sie es noch einmal.';

  @override
  String get signInSessionExpired => 'Ihre Anmeldung ist abgelaufen. Bitte melden Sie sich neu an.';

  @override
  String get signInCodeTitle => 'Code eingeben';

  @override
  String signInCodeIntro(String email, String time) {
    return 'Wir haben einen Code an $email geschickt. Er gilt bis $time Uhr.';
  }

  @override
  String get signInCodeLabel => 'Code';

  @override
  String get signInSubmit => 'Anmelden';

  @override
  String get signInIncompleteCode => 'Bitte alle sechs Ziffern eingeben.';

  @override
  String get signInInvalidCode => 'Dieser Code passt nicht. Bitte den Code aus der neuesten E-Mail eingeben.';

  @override
  String get signInCodeResent => 'Wir haben Ihnen einen neuen Code geschickt.';

  @override
  String get signInResendCode => 'Neuen Code senden';

  @override
  String get signInChangeEmail => 'Andere E-Mail-Adresse';

  @override
  String get signInWayLabel => 'Anmelden mit';

  @override
  String get signInWayEmail => 'Mit E-Mail';

  @override
  String get signInWayUsername => 'Mit Benutzername';

  @override
  String get signInPasswordIntro => 'Benutzername und Passwort bekommen Sie von Ihrer Leitstelle.';

  @override
  String get signInUsernameLabel => 'Benutzername';

  @override
  String get signInPasswordLabel => 'Passwort';

  @override
  String get signInShowPassword => 'Passwort zeigen';

  @override
  String get signInHidePassword => 'Passwort verbergen';

  @override
  String get signInMissingUsername => 'Bitte geben Sie Ihren Benutzernamen ein.';

  @override
  String get signInMissingPassword => 'Bitte geben Sie Ihr Passwort ein.';

  @override
  String get signInInvalidCredentials => 'Benutzername oder Passwort stimmt nicht. Achten Sie auf die Bindestriche, etwa sonnig-ahorn-27.';

  @override
  String signInPasswordLockedMinutes(int minutes) {
    final intl.NumberFormat minutesNumberFormat = intl.NumberFormat.compact(locale: localeName);
    final String minutesString = minutesNumberFormat.format(minutes);

    String _temp0 = intl.Intl.pluralLogic(
      minutes,
      locale: localeName,
      other: 'Zu viele Versuche. Bitte warten Sie $minutesString Minuten, oder fragen Sie die Leitstelle nach einem neuen Passwort.',
      one: 'Zu viele Versuche. Bitte warten Sie 1 Minute, oder fragen Sie die Leitstelle nach einem neuen Passwort.',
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
      other: 'Zu viele Versuche. Bitte warten Sie $hoursString Stunden, oder fragen Sie die Leitstelle nach einem neuen Passwort.',
      one: 'Zu viele Versuche. Bitte warten Sie 1 Stunde, oder fragen Sie die Leitstelle nach einem neuen Passwort.',
    );
    return '$_temp0';
  }

  @override
  String get rolePlatformAdmin => 'Plattform-Administration';

  @override
  String get roleAdmin => 'Administration der Leitstelle';

  @override
  String get roleDispatcher => 'Disposition in der Leitstelle';

  @override
  String get roleDriver => 'Fahrdienst';

  @override
  String get roleUndefined => 'Andere Rolle';

  @override
  String get passengerNeedWheelchair => 'Rollstuhl';

  @override
  String get passengerNeedWalkingAid => 'Rollator oder Gehhilfe';

  @override
  String get passengerNeedMoreTimeToBoard => 'Mehr Zeit beim Ein- und Aussteigen';

  @override
  String get passengerNeedHelpToBoard => 'Hilfe beim Ein- und Aussteigen';

  @override
  String get passengerNeedAssistanceDog => 'Assistenzhund';

  @override
  String get passengerNeedUndefined => 'Andere Unterstützung';

  @override
  String get mapZoomIn => 'Vergrößern';

  @override
  String get mapZoomOut => 'Verkleinern';

  @override
  String get mapAttributionShow => 'Kartenquellen zeigen';

  @override
  String get mapAttributionHide => 'Kartenquellen ausblenden';

  @override
  String get mapAttributionDataFrom => 'Daten von';

  @override
  String get addressSearchNoConnection => 'Keine Verbindung. Bitte prüfen Sie Ihr Internet und versuchen Sie es noch einmal.';

  @override
  String get addressSearchUnavailable => 'Die Adresssuche antwortet gerade nicht. Bitte versuchen Sie es gleich noch einmal.';

  @override
  String get addressSearchOutsideArea => 'Hier ist keine Adresse in der Nähe.';

  @override
  String get addressSearchFailed => 'Die Suche hat nicht geklappt. Bitte versuchen Sie es noch einmal.';

  @override
  String get fieldLoading => 'Lädt …';

  @override
  String get addressFieldSearching => 'Sucht …';

  @override
  String get addressFieldNoMatch => 'Keine passende Adresse gefunden. Prüfen Sie die Schreibweise, oder wählen Sie den Ort auf der Karte.';

  @override
  String get addressFieldSuggestions => 'Gefundene Adressen';

  @override
  String get addressFieldPickOnMap => 'Auf der Karte wählen';

  @override
  String get placePickerHint => 'Verschieben Sie die Karte, bis die Nadel auf den Ort zeigt.';

  @override
  String get placePickerHintWithAreas => 'Verschieben Sie die Karte, bis die Nadel auf den Ort zeigt. Fahrten beginnen und enden in den markierten Gebieten.';

  @override
  String get placePickerLookingUp => 'Adresse wird gesucht …';

  @override
  String get placePickerTake => 'Diesen Ort nehmen';

  @override
  String get placePickerClose => 'Schließen';

  @override
  String get placePickerZoomIn => 'Zoomen Sie näher heran, um einen Ort zu wählen.';

  @override
  String get shellNavigation => 'Hauptnavigation';

  @override
  String get themeModeTitle => 'Darstellung';

  @override
  String get themeModeLight => 'Hell';

  @override
  String get themeModeDark => 'Dunkel';

  @override
  String get themeModeSystem => 'System';

  @override
  String get themeModeSystemHint => 'Mit „System“ richtet sich die App nach Ihrem Gerät: hell oder dunkel, wie Ihr Gerät eingestellt ist.';

  @override
  String get pickerApply => 'Übernehmen';

  @override
  String get pickerClose => 'Schließen';

  @override
  String get pickerTimeHint => 'Uhrzeit wählen';

  @override
  String get pickerDateHint => 'Tag wählen';

  @override
  String pickerClear(String label) {
    return '$label leeren';
  }

  @override
  String get pickerTimeTypedHint => 'Uhrzeit eingeben, z. B. 14:30';

  @override
  String get pickerToday => 'Heute';

  @override
  String get pickerTomorrow => 'Morgen';

  @override
  String get pickerDayAfterTomorrow => 'Übermorgen';

  @override
  String get legalTextImprint => 'Impressum';

  @override
  String get legalTextPrivacyNotice => 'Datenschutzhinweise';

  @override
  String get legalTextConditionsOfCarriage => 'Beförderungsbedingungen';

  @override
  String get legalTextAccessibilityStatement => 'Erklärung zur Barrierefreiheit';

  @override
  String get legalTextUndefined => 'Rechtstext';

  @override
  String get legalLinksLabel => 'Rechtliches';

  @override
  String legalTextVersion(int version, String date) {
    return 'Fassung $version vom $date';
  }

  @override
  String get legalTextBack => 'Zurück';

  @override
  String get legalTextNotPublished => 'Dieser Text ist noch nicht veröffentlicht.';

  @override
  String get legalTextOnOwnPage => 'Dieser Text steht auf einer eigenen Seite.';

  @override
  String get legalTextOpenPage => 'Seite öffnen';

  @override
  String get stopPlaceKindStop => 'Haltestelle';

  @override
  String get stopPlaceKindVirtualStop => 'Virtuelle Haltestelle';

  @override
  String get stopPlaceKindUndefined => 'Haltestelle';

  @override
  String stopPlaceDetail(String kind, String walk) {
    return '$kind · $walk';
  }

  @override
  String walk(String distance, int minutes) {
    final intl.NumberFormat minutesNumberFormat = intl.NumberFormat.compact(locale: localeName);
    final String minutesString = minutesNumberFormat.format(minutes);

    return '$distance, $minutesString Min. zu Fuß';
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
    return '$stars von 5 Sternen';
  }
}
