import "dart:math";

import "package:flutter/widgets.dart";
import "package:ruvia_kit/l10n/ruvia_kit_localizations.dart";

/// How the apps write a walk to a stop place: its length rounded to ten metres, or to a
/// tenth of a kilometre from one kilometre on, and its time in whole minutes, rounded up.
class RuviaWalk {
  const RuviaWalk._();

  /// The minutes of a walk of [seconds], at least one.
  static int minutes(int seconds) => max(1, (seconds / 60).ceil());

  /// The length of a walk of [metres], such as "280 m" or "1,2 km".
  static String distance(BuildContext context, int metres) {
    final l10n = RuviaKitLocalizations.of(context)!;
    final rounded = metres < 10 ? 10 : (metres / 10).round() * 10;

    return rounded < 1000 ? l10n.walkMetres(rounded) : l10n.walkKilometres((metres / 100).round() / 10);
  }

  /// The walk on one line, such as "280 m, 4 Min. zu Fuß".
  static String text(BuildContext context, {required int metres, required int seconds}) {
    return RuviaKitLocalizations.of(context)!.walk(distance(context, metres), minutes(seconds));
  }
}
