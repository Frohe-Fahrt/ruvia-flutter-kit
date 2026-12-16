import "package:flutter/material.dart";
import "package:ruvia_kit/config/palette.dart";

/// The RUVIA colour tokens of one mode, and its shadows, as a theme extension.
///
/// Read them with `RuviaColors.of(context)`: the `ColorScheme` knows only some roles,
/// so everything else (mint, gold, the soft surfaces, the route, the map) lives here.
class RuviaColors extends ThemeExtension<RuviaColors> {
  final Color bg;
  final Color surface;
  final Color field;
  final Color line;
  final Color lineStrong;
  final Color track;
  final Color navy;
  final Color ink;
  final Color inkMuted;
  final Color primary;
  final Color onPrimary;
  final Color mint;
  final Color mintSoft;
  final Color gold;
  final Color goldSoft;

  /// A chosen star of a rating, and the outline of a star that stands for stars.
  final Color star;
  final Color green;
  final Color successText;
  final Color error;
  final Color errorText;
  final Color errorSoft;
  final Color route;
  final Color stop;
  final Color onStop;
  final Color scrim;
  final Color mapLand;
  final Color mapRoad;
  final Color mapWater;
  final Color mapGreen;
  final List<BoxShadow> shadowCard;
  final List<BoxShadow> shadowSheet;
  final List<BoxShadow> shadowFloat;

  const RuviaColors({
    required this.bg,
    required this.surface,
    required this.field,
    required this.line,
    required this.lineStrong,
    required this.track,
    required this.navy,
    required this.ink,
    required this.inkMuted,
    required this.primary,
    required this.onPrimary,
    required this.mint,
    required this.mintSoft,
    required this.gold,
    required this.goldSoft,
    required this.star,
    required this.green,
    required this.successText,
    required this.error,
    required this.errorText,
    required this.errorSoft,
    required this.route,
    required this.stop,
    required this.onStop,
    required this.scrim,
    required this.mapLand,
    required this.mapRoad,
    required this.mapWater,
    required this.mapGreen,
    required this.shadowCard,
    required this.shadowSheet,
    required this.shadowFloat,
  });

  /// The light mode, RUVIA's default.
  static const RuviaColors light = RuviaColors(
    bg: Palette.bgLight,
    surface: Palette.surfaceLight,
    field: Palette.fieldLight,
    line: Palette.lineLight,
    lineStrong: Palette.lineStrongLight,
    track: Palette.trackLight,
    navy: Palette.navy,
    ink: Palette.inkLight,
    inkMuted: Palette.inkMutedLight,
    primary: Palette.primaryLight,
    onPrimary: Palette.onPrimaryLight,
    mint: Palette.mint,
    mintSoft: Palette.mintSoftLight,
    gold: Palette.gold,
    goldSoft: Palette.goldSoftLight,
    star: Palette.starLight,
    green: Palette.green,
    successText: Palette.successTextLight,
    error: Palette.errorLight,
    errorText: Palette.errorTextLight,
    errorSoft: Palette.errorSoftLight,
    route: Palette.routeLight,
    stop: Palette.stopLight,
    onStop: Palette.onStopLight,
    scrim: Palette.scrimLight,
    mapLand: Palette.mapLandLight,
    mapRoad: Palette.mapRoadLight,
    mapWater: Palette.mapWaterLight,
    mapGreen: Palette.mapGreenLight,
    shadowCard: [
      BoxShadow(color: Palette.shadowCardNearLight, offset: Offset(0, 1), blurRadius: 2),
      BoxShadow(color: Palette.shadowCardFarLight, offset: Offset(0, 8), blurRadius: 24),
    ],
    shadowSheet: [BoxShadow(color: Palette.shadowSheetLight, offset: Offset(0, -8), blurRadius: 32)],
    shadowFloat: [BoxShadow(color: Palette.shadowFloatLight, offset: Offset(0, 4), blurRadius: 16)],
  );

  /// The dark mode: the driver app at night, the control room on shift; borders in `line` replace card shadows.
  static const RuviaColors dark = RuviaColors(
    bg: Palette.bgDark,
    surface: Palette.surfaceDark,
    field: Palette.fieldDark,
    line: Palette.lineDark,
    lineStrong: Palette.lineStrongDark,
    track: Palette.trackDark,
    navy: Palette.navy,
    ink: Palette.inkDark,
    inkMuted: Palette.inkMutedDark,
    primary: Palette.primaryDark,
    onPrimary: Palette.onPrimaryDark,
    mint: Palette.mint,
    mintSoft: Palette.mintSoftDark,
    gold: Palette.gold,
    goldSoft: Palette.goldSoftDark,
    star: Palette.gold,
    green: Palette.green,
    successText: Palette.successTextDark,
    error: Palette.errorDark,
    errorText: Palette.errorTextDark,
    errorSoft: Palette.errorSoftDark,
    route: Palette.routeDark,
    stop: Palette.stopDark,
    onStop: Palette.onStopDark,
    scrim: Palette.scrimDark,
    mapLand: Palette.mapLandDark,
    mapRoad: Palette.mapRoadDark,
    mapWater: Palette.mapWaterDark,
    mapGreen: Palette.mapGreenDark,
    shadowCard: [],
    shadowSheet: [BoxShadow(color: Palette.shadowSheetDark, offset: Offset(0, -8), blurRadius: 32)],
    shadowFloat: [BoxShadow(color: Palette.shadowFloatDark, offset: Offset(0, 4), blurRadius: 16)],
  );

  /// The colours of the theme around [context].
  static RuviaColors of(BuildContext context) => Theme.of(context).extension<RuviaColors>()!;

  @override
  RuviaColors copyWith({
    Color? bg,
    Color? surface,
    Color? field,
    Color? line,
    Color? lineStrong,
    Color? track,
    Color? navy,
    Color? ink,
    Color? inkMuted,
    Color? primary,
    Color? onPrimary,
    Color? mint,
    Color? mintSoft,
    Color? gold,
    Color? goldSoft,
    Color? star,
    Color? green,
    Color? successText,
    Color? error,
    Color? errorText,
    Color? errorSoft,
    Color? route,
    Color? stop,
    Color? onStop,
    Color? scrim,
    Color? mapLand,
    Color? mapRoad,
    Color? mapWater,
    Color? mapGreen,
    List<BoxShadow>? shadowCard,
    List<BoxShadow>? shadowSheet,
    List<BoxShadow>? shadowFloat,
  }) {
    return RuviaColors(
      bg: bg ?? this.bg,
      surface: surface ?? this.surface,
      field: field ?? this.field,
      line: line ?? this.line,
      lineStrong: lineStrong ?? this.lineStrong,
      track: track ?? this.track,
      navy: navy ?? this.navy,
      ink: ink ?? this.ink,
      inkMuted: inkMuted ?? this.inkMuted,
      primary: primary ?? this.primary,
      onPrimary: onPrimary ?? this.onPrimary,
      mint: mint ?? this.mint,
      mintSoft: mintSoft ?? this.mintSoft,
      gold: gold ?? this.gold,
      goldSoft: goldSoft ?? this.goldSoft,
      star: star ?? this.star,
      green: green ?? this.green,
      successText: successText ?? this.successText,
      error: error ?? this.error,
      errorText: errorText ?? this.errorText,
      errorSoft: errorSoft ?? this.errorSoft,
      route: route ?? this.route,
      stop: stop ?? this.stop,
      onStop: onStop ?? this.onStop,
      scrim: scrim ?? this.scrim,
      mapLand: mapLand ?? this.mapLand,
      mapRoad: mapRoad ?? this.mapRoad,
      mapWater: mapWater ?? this.mapWater,
      mapGreen: mapGreen ?? this.mapGreen,
      shadowCard: shadowCard ?? this.shadowCard,
      shadowSheet: shadowSheet ?? this.shadowSheet,
      shadowFloat: shadowFloat ?? this.shadowFloat,
    );
  }

  @override
  RuviaColors lerp(RuviaColors? other, double t) {
    if (other == null) return this;
    return RuviaColors(
      bg: Color.lerp(bg, other.bg, t)!,
      surface: Color.lerp(surface, other.surface, t)!,
      field: Color.lerp(field, other.field, t)!,
      line: Color.lerp(line, other.line, t)!,
      lineStrong: Color.lerp(lineStrong, other.lineStrong, t)!,
      track: Color.lerp(track, other.track, t)!,
      navy: Color.lerp(navy, other.navy, t)!,
      ink: Color.lerp(ink, other.ink, t)!,
      inkMuted: Color.lerp(inkMuted, other.inkMuted, t)!,
      primary: Color.lerp(primary, other.primary, t)!,
      onPrimary: Color.lerp(onPrimary, other.onPrimary, t)!,
      mint: Color.lerp(mint, other.mint, t)!,
      mintSoft: Color.lerp(mintSoft, other.mintSoft, t)!,
      gold: Color.lerp(gold, other.gold, t)!,
      goldSoft: Color.lerp(goldSoft, other.goldSoft, t)!,
      star: Color.lerp(star, other.star, t)!,
      green: Color.lerp(green, other.green, t)!,
      successText: Color.lerp(successText, other.successText, t)!,
      error: Color.lerp(error, other.error, t)!,
      errorText: Color.lerp(errorText, other.errorText, t)!,
      errorSoft: Color.lerp(errorSoft, other.errorSoft, t)!,
      route: Color.lerp(route, other.route, t)!,
      stop: Color.lerp(stop, other.stop, t)!,
      onStop: Color.lerp(onStop, other.onStop, t)!,
      scrim: Color.lerp(scrim, other.scrim, t)!,
      mapLand: Color.lerp(mapLand, other.mapLand, t)!,
      mapRoad: Color.lerp(mapRoad, other.mapRoad, t)!,
      mapWater: Color.lerp(mapWater, other.mapWater, t)!,
      mapGreen: Color.lerp(mapGreen, other.mapGreen, t)!,
      shadowCard: BoxShadow.lerpList(shadowCard, other.shadowCard, t)!,
      shadowSheet: BoxShadow.lerpList(shadowSheet, other.shadowSheet, t)!,
      shadowFloat: BoxShadow.lerpList(shadowFloat, other.shadowFloat, t)!,
    );
  }
}
