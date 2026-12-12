/// Spacing on the 4 px grid (`space-*` tokens).
class RuviaSpacing {
  /// Icon to text in chips, a line to its second line.
  static const double space1 = 4;

  /// Closely related elements, button groups.
  static const double space2 = 8;

  /// Between fields and list entries.
  static const double space3 = 12;

  /// Card padding in the apps, page margin on a phone.
  static const double space4 = 16;

  /// Card padding in the portal.
  static const double space5 = 20;

  /// Between sections, page margin in the portal on a tablet.
  static const double space6 = 24;

  /// Between large blocks, page margin in the portal on a desktop.
  static const double space8 = 32;

  /// Air above page titles, empty states.
  static const double space12 = 48;
}

/// Corner radii (`radius-*` tokens).
class RuviaRadius {
  /// Chips, timeline bars, small surfaces.
  static const double sm = 8;

  /// Buttons, fields, segments.
  static const double md = 12;

  /// Cards and list groups.
  static const double lg = 16;

  /// The top corners of bottom sheets.
  static const double xl = 24;

  /// Avatars, stops of the trip timeline, pills.
  static const double full = 999;
}

/// Sizes and strokes (`size-*` and `stroke-*` tokens), and the width content keeps to.
class RuviaSize {
  /// Height of buttons and fields in the apps; the smallest tap target.
  static const double control = 48;

  /// Height of buttons and fields in the portal.
  static const double controlSmall = 40;

  static const double icon = 24;
  static const double iconSmall = 20;
  static const double avatar = 40;

  /// A stop of the trip timeline.
  static const double stop = 14;

  /// The vehicle of a ride, on the map and beside its live status.
  static const double vehicle = 18;

  static const double strokeIcon = 1.5;

  /// The line of the trip timeline; 5 on the map.
  static const double strokeRoute = 3;

  /// Content wider than this is centred, on tablets and in the browser.
  static const double contentMaxWidth = 480;

  /// A window narrower than this is a phone (Material's compact window class), where
  /// screens pin their main actions to the bottom, within reach of the thumb.
  static const double compactWindowMaxWidth = 600;
}
