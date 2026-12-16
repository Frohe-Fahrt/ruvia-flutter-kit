import "package:flutter/material.dart";
import "package:ruvia_kit/l10n/ruvia_kit_localizations.dart";

/// What a passenger needs on a ride, so that the driver knows and the ride gets the time
/// it takes. No diagnoses: only what helps on the way.
enum PassengerNeed {
  wheelchair("WHEELCHAIR", icon: Icons.accessible),
  walkingAid("WALKING_AID", icon: Icons.assist_walker),
  moreTimeToBoard("MORE_TIME_TO_BOARD", icon: Icons.hourglass_empty),
  helpToBoard("HELP_TO_BOARD", icon: Icons.back_hand_outlined),
  assistanceDog("ASSISTANCE_DOG", icon: Icons.pets_outlined),
  companion("COMPANION", icon: Icons.people_outline),
  undefined("UNDEFINED", icon: Icons.help_outline);

  final String label;
  final IconData icon;

  const PassengerNeed(this.label, {required this.icon});

  /// The needs a profile offers, in the order a form shows them.
  static const List<PassengerNeed> profileChoices = [wheelchair, walkingAid, moreTimeToBoard, helpToBoard, assistanceDog, companion];

  /// The needs a ride offers: those of a profile but [wheelchair], which a ride counts
  /// in its wheelchairs.
  static const List<PassengerNeed> rideChoices = [walkingAid, moreTimeToBoard, helpToBoard, assistanceDog, companion];

  String getName(BuildContext context) {
    final l10n = RuviaKitLocalizations.of(context)!;

    return switch (this) {
      wheelchair => l10n.passengerNeedWheelchair,
      walkingAid => l10n.passengerNeedWalkingAid,
      moreTimeToBoard => l10n.passengerNeedMoreTimeToBoard,
      helpToBoard => l10n.passengerNeedHelpToBoard,
      assistanceDog => l10n.passengerNeedAssistanceDog,
      companion => l10n.passengerNeedCompanion,
      undefined => l10n.passengerNeedUndefined,
    };
  }

  static PassengerNeed fromString(String label) {
    return PassengerNeed.values.firstWhere((need) => need.label == label, orElse: () => PassengerNeed.undefined);
  }

  /// The needs of a list the API sent; an empty list for null.
  static List<PassengerNeed> listFromStrings(List<dynamic>? labels) {
    return labels == null ? [] : [for (var label in labels) fromString(label)];
  }

  /// What a ride shows of its needs: [wheelchair] first when it carries [wheelchairs],
  /// then its [needs], each once.
  static List<PassengerNeed> ofRide(List<PassengerNeed> needs, {int wheelchairs = 0}) {
    return {if (wheelchairs > 0) wheelchair, ...needs}.toList();
  }
}
