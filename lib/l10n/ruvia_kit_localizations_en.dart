// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'ruvia_kit_localizations.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class RuviaKitLocalizationsEn extends RuviaKitLocalizations {
  RuviaKitLocalizationsEn([String locale = 'en']) : super(locale);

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
  String get rolePlatformAdmin => 'Platform admin';

  @override
  String get roleDispatcher => 'Dispatcher in the dispatch centre';

  @override
  String get roleDriver => 'Driver';

  @override
  String get roleUndefined => 'Other role';

  @override
  String get organisationKindAuthority => 'Authority';

  @override
  String get organisationKindOperator => 'Operator';

  @override
  String get organisationKindUndefined => 'Organisation';

  @override
  String get platformRolePlatformAdmin => 'Platform admin';

  @override
  String get platformRoleUndefined => 'Other platform role';

  @override
  String get mapZoomIn => 'Zoom in';

  @override
  String get mapZoomOut => 'Zoom out';
}
