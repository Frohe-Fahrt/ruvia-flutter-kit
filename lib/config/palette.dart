import "package:flutter/painting.dart";

/// Every colour of the RUVIA design system (`design/tokens.json`), light and dark.
///
/// Widgets read colours through [RuviaColors], which holds the values of the current
/// mode; only the theme builds from [Palette] directly.
class Palette {
  // Brand: the same in both modes.
  static const Color navy = Color(0xFF1D2B4F);
  static const Color mint = Color(0xFF8FD3B6);
  static const Color gold = Color(0xFFF2B134);

  /// A chosen star on light surfaces: gold darkened to a contrast of at least 3:1 with
  /// the surface and the background.
  static const Color starLight = Color(0xFFB87E00);
  static const Color green = Color(0xFF2F9A74);

  // Surfaces.
  static const Color bgLight = Color(0xFFEEF1F6);
  static const Color bgDark = Color(0xFF121A2E);
  static const Color surfaceLight = Color(0xFFF9FAFC);
  static const Color surfaceDark = Color(0xFF1A2440);
  static const Color fieldLight = Color(0xFFFFFFFF);
  static const Color fieldDark = Color(0xFF212C4B);
  static const Color trackLight = Color(0xFFE8ECF4);
  static const Color trackDark = Color(0xFF24304F);

  // Lines.
  static const Color lineLight = Color(0xFFDDE2EC);
  static const Color lineDark = Color(0xFF2C3858);
  static const Color lineStrongLight = Color(0xFF7C88A1);
  static const Color lineStrongDark = Color(0xFF707C9C);

  // Text.
  static const Color inkLight = navy;
  static const Color inkDark = Color(0xFFEEF1F6);
  static const Color inkMutedLight = Color(0xFF4D5A76);
  static const Color inkMutedDark = Color(0xFFA3AEC6);

  // Actions.
  static const Color primaryLight = navy;
  static const Color primaryDark = mint;
  static const Color onPrimaryLight = Color(0xFFFFFFFF);
  static const Color onPrimaryDark = navy;

  // Status.
  static const Color mintSoftLight = Color(0xFFE2F4EC);
  static const Color mintSoftDark = Color(0xFF1D3A40);
  static const Color goldSoftLight = Color(0xFFFDF0D5);
  static const Color goldSoftDark = Color(0xFF3A3121);
  static const Color successTextLight = Color(0xFF23775A);
  static const Color successTextDark = Color(0xFF5CC19A);
  static const Color errorLight = Color(0xFFC8553D);
  static const Color errorDark = Color(0xFFE8806A);
  static const Color errorTextLight = Color(0xFFB04530);
  static const Color errorTextDark = Color(0xFFE8806A);
  static const Color errorSoftLight = Color(0xFFF9E6E1);
  static const Color errorSoftDark = Color(0xFF3D2426);

  // Trip timeline and route: the same as ink.
  static const Color routeLight = inkLight;
  static const Color routeDark = inkDark;

  // Stop places: the sign of a stop on the map and in a list.
  static const Color stopLight = Color(0xFF2F6DB5);
  static const Color stopDark = Color(0xFF4A86CF);
  static const Color onStopLight = Color(0xFFFFFFFF);
  static const Color onStopDark = Color(0xFFFFFFFF);

  // Overlays.
  static const Color scrimLight = Color.fromRGBO(18, 26, 46, 0.48);
  static const Color scrimDark = Color.fromRGBO(6, 10, 20, 0.64);

  // Map style.
  static const Color mapLandLight = Color(0xFFE9EDF3);
  static const Color mapLandDark = Color(0xFF161F37);
  static const Color mapRoadLight = Color(0xFFFFFFFF);
  static const Color mapRoadDark = Color(0xFF26314F);
  static const Color mapWaterLight = Color(0xFFD3E3EE);
  static const Color mapWaterDark = Color(0xFF14283F);
  static const Color mapGreenLight = Color(0xFFDCEFE4);
  static const Color mapGreenDark = Color(0xFF173029);

  // Shadows.
  static const Color shadowCardNearLight = Color.fromRGBO(29, 43, 79, 0.05);
  static const Color shadowCardFarLight = Color.fromRGBO(29, 43, 79, 0.06);
  static const Color shadowSheetLight = Color.fromRGBO(29, 43, 79, 0.12);
  static const Color shadowSheetDark = Color.fromRGBO(0, 0, 0, 0.4);
  static const Color shadowFloatLight = Color.fromRGBO(29, 43, 79, 0.16);
  static const Color shadowFloatDark = Color.fromRGBO(0, 0, 0, 0.5);
}
