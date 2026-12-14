import "dart:math";

import "package:flutter/foundation.dart";
import "package:flutter/material.dart";
import "package:maplibre_gl/maplibre_gl.dart";
import "package:ruvia_kit/config/ruvia_colors.dart";
import "package:ruvia_kit/config/ruvia_dimensions.dart";
import "package:ruvia_kit/presentation/components/map/ruvia_map_area.dart";
import "package:ruvia_kit/presentation/components/map/ruvia_map_attribution.dart";
import "package:ruvia_kit/presentation/components/map/ruvia_map_geojson.dart";
import "package:ruvia_kit/presentation/components/map/ruvia_map_zoom_buttons.dart";

/// A map of OpenFreeMap (Positron, or Fiord in the dark theme), with its names in the
/// app's language where the map data has them, that draws [areas] as outlines on the
/// map as it is, with the map around them dimmed (a faulty area as a surface in error,
/// cutting out nothing) and the label of each in its middle, [points] as rings and
/// [markers] as the dots of a trip's pick-up and drop-off and of vehicles, each with its
/// label to its right, and the signs of stop places below them, with their names where
/// there is room, and frames all of them
/// above the map data's attribution in its bottom right, again whenever they change, or
/// only when [frameKey] changes; a single place is framed at street level. With nothing
/// to frame, or when it [framesShapes] not, it shows [center] at street level, or
/// Germany. Zoom buttons sit in its top right corner.
///
/// It fills its constraints, so give it a size. On the web the map is
/// maplibre-gl-js, which the plugin loads from unpkg.com, and the mouse wheel scrolls
/// the page around it: the buttons and a double click zoom. A map that [fillsScreen]
/// has no page around it: its corners are square and the wheel zooms it. In a browser
/// its credit is folded behind an (i), [RuviaMapAttribution]; in an app MapLibre shows
/// its own (i).
class RuviaAreaMap extends StatefulWidget {
  /// The OpenFreeMap style in the light theme.
  static const String lightStyle = "https://tiles.openfreemap.org/styles/positron";

  /// The OpenFreeMap style in the dark theme: navy like the apps, and its names read on
  /// it, where Dark writes them in dark grey on black.
  static const String darkStyle = "https://tiles.openfreemap.org/styles/fiord";

  /// The font of the maps' labels; the glyphs come from the styles' own server, which has it.
  static const String labelFont = "Noto Sans Bold";

  /// Whether the map runs in a browser; tests set it to see the web's map.
  @visibleForTesting
  static bool debugRunsOnWeb = kIsWeb;

  final List<RuviaMapArea> areas;
  final List<RuviaMapPoint> points;
  final List<RuviaMapMarker> markers;

  /// Where the map starts when it has nothing to frame.
  final RuviaMapPoint? center;

  /// Called with the map's centre and zoom whenever the map comes to rest, as after it
  /// was dragged or zoomed.
  final Function(RuviaMapPoint center, double zoom)? onCenterIdle;
  final bool fillsScreen;

  /// When set, the map frames its shapes the first time it has any, and again only when
  /// [frameKey] changes: shapes that move, such as vehicles that report where they are,
  /// keep the view the user chose. Without it the map frames them whenever they change.
  final Object? frameKey;

  /// Whether the map moves to show its shapes. A map that starts where the user already
  /// is, such as a place picker opened at the place chosen before, keeps [center] and
  /// draws its shapes around it.
  final bool framesShapes;

  const RuviaAreaMap({
    super.key,
    this.areas = const [],
    this.points = const [],
    this.markers = const [],
    this.center,
    this.onCenterIdle,
    this.fillsScreen = false,
    this.frameKey,
    this.framesShapes = true,
  });

  @override
  State<RuviaAreaMap> createState() => _RuviaAreaMapState();
}

class _RuviaAreaMapState extends State<RuviaAreaMap> {
  static const String _maskSource = "ruvia-areas-mask";
  static const String _areasSource = "ruvia-areas";
  static const String _outlinesSource = "ruvia-area-outlines";
  static const String _areaLabelsSource = "ruvia-area-labels";
  static const String _pointsSource = "ruvia-points";
  static const String _markersSource = "ruvia-markers";
  static const CameraPosition _germany = CameraPosition(target: LatLng(51.16, 10.45), zoom: 5);

  /// The zoom of a single place: its street and the streets around.
  static const double _streetZoom = 16;
  // The credit sits in the bottom right. Opened in a browser on a map as narrow as a
  // phone it wraps to two lines, about 54 px high with its margin, so an area's lower
  // edge is framed above it.
  static const EdgeInsets _framePadding = EdgeInsets.fromLTRB(RuviaSpacing.space8, RuviaSpacing.space8, RuviaSpacing.space8, RuviaSpacing.space8 * 2);

  /// The room a label takes to the right of its marker: at least as for a plate such as
  /// LUP-RB 101, about 7 px a character of the bold font with the gap to the marker,
  /// and no more than a long stop name takes on a phone's map.
  static const double _labelMinWidth = RuviaSpacing.space8 * 3;
  static const double _labelMaxWidth = RuviaSpacing.space8 * 5;
  static const double _labelCharacterWidth = 7;
  static const double _labelGap = 14;

  /// The radius of a stop's disc, which holds its H, and of a virtual stop's ring.
  static const double _stopPlaceRadius = 9;
  static const double _virtualStopPlaceRadius = 6;

  /// How far the theme's scrim dims the map outside the areas: enough to set them
  /// apart, little enough to read the places around them. Fiord's navy needs more.
  static const double _maskOpacityLight = 0.22;
  static const double _maskOpacityDark = 0.45;

  MapLibreMapController? _controller;
  bool _styleLoaded = false;
  bool _framed = false;
  Brightness? _brightness;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final brightness = Theme.of(context).brightness;
    // A new theme loads another style, which drops the sources until it has loaded.
    if (_brightness != null && _brightness != brightness) _styleLoaded = false;
    _brightness = brightness;
  }

  @override
  void didUpdateWidget(RuviaAreaMap oldWidget) {
    super.didUpdateWidget(oldWidget);
    final changed =
        !listEquals(oldWidget.areas, widget.areas) || !listEquals(oldWidget.points, widget.points) || !listEquals(oldWidget.markers, widget.markers);
    final reframe = widget.frameKey == null ? changed : widget.frameKey != oldWidget.frameKey;
    if (_styleLoaded && (changed || reframe)) _showShapes(frame: reframe);
  }

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    final colors = RuviaColors.of(context);
    final center = widget.center;
    final onCenterIdle = widget.onCenterIdle;

    return ClipRRect(
      borderRadius: BorderRadius.circular(widget.fillsScreen ? 0 : RuviaRadius.md),
      child: Stack(
        children: [
          MapLibreMap(
            styleString: dark ? RuviaAreaMap.darkStyle : RuviaAreaMap.lightStyle,
            initialCameraPosition: center == null ? _germany : CameraPosition(target: LatLng(center.latitude, center.longitude), zoom: _streetZoom),
            minMaxZoomPreference: const MinMaxZoomPreference(null, 18),
            onMapCreated: (controller) => _controller = controller,
            onStyleLoadedCallback: _onStyleLoaded,
            rotateGesturesEnabled: false,
            tiltGesturesEnabled: false,
            // In a browser the wheel would zoom the map and scroll the page at once.
            zoomGesturesEnabled: widget.fillsScreen || !RuviaAreaMap.debugRunsOnWeb,
            trackCameraPosition: onCenterIdle != null,
            onCameraIdle: onCenterIdle == null ? null : () => _reportCenter(onCenterIdle),
            doubleClickZoomEnabled: true,
            compassEnabled: false,
            logoEnabled: false,
            annotationOrder: const [],
            // In a browser the kit credits the map itself, folded behind an (i).
            attributionEnabled: !RuviaAreaMap.debugRunsOnWeb,
            attributionButtonPosition: AttributionButtonPosition.bottomRight,
            attributionButtonColor: colors.inkMuted,
          ),
          Positioned(
            top: RuviaSpacing.space3,
            right: RuviaSpacing.space3,
            child: RuviaMapZoomButtons(
              onZoomIn: () => _controller?.animateCamera(CameraUpdate.zoomIn()),
              onZoomOut: () => _controller?.animateCamera(CameraUpdate.zoomOut()),
            ),
          ),
          if (RuviaAreaMap.debugRunsOnWeb)
            const Positioned(
              left: RuviaSpacing.space2,
              right: RuviaSpacing.space2,
              bottom: RuviaSpacing.space2,
              child: Align(alignment: Alignment.bottomRight, child: RuviaMapAttribution()),
            ),
        ],
      ),
    );
  }

  Future<void> _onStyleLoaded() async {
    final controller = _controller;
    if (controller == null) return;
    // The layers take their colours once, here. The theme animates from light to dark,
    // and the new style can load before it ends, so they take the theme's final colours.
    final dark = Theme.of(context).brightness == Brightness.dark;
    final colors = dark ? RuviaColors.dark : RuviaColors.light;
    final primary = colors.primary.toHexStringRGB();
    final error = colors.error.toHexStringRGB();
    final green = colors.green.toHexStringRGB();
    final gold = colors.gold.toHexStringRGB();
    final ink = colors.ink.toHexStringRGB();
    final surface = colors.surface.toHexStringRGB();
    final scrim = colors.scrim.toHexStringRGB();
    final stop = colors.stop.toHexStringRGB();
    final onStop = colors.onStop.toHexStringRGB();
    final language = Localizations.maybeLocaleOf(context)?.languageCode ?? "de";
    final areas = widget.areas;
    final points = widget.points;
    final markers = widget.markers;

    await controller.addGeoJsonSource(_maskSource, maskFeatureCollection(areas));
    await controller.addGeoJsonSource(_areasSource, areasFeatureCollection(areas));
    await controller.addGeoJsonSource(_outlinesSource, outlinesFeatureCollection(areas));
    await controller.addGeoJsonSource(_areaLabelsSource, areaLabelsFeatureCollection(areas));
    await controller.addGeoJsonSource(_pointsSource, pointsFeatureCollection(points));
    await controller.addGeoJsonSource(_markersSource, markersFeatureCollection(markers));
    // First, so that the outlines, rings and markers show above it.
    await controller.addFillLayer(
      _maskSource,
      "ruvia-areas-mask",
      FillLayerProperties(fillColor: scrim, fillOpacity: dark ? _maskOpacityDark : _maskOpacityLight),
      enableInteraction: false,
    );
    await controller.addFillLayer(
      _areasSource,
      "ruvia-areas-faulty-fill",
      FillLayerProperties(fillColor: error, fillOpacity: 0.10),
      filter: _ofType(RuviaMapAreaType.faulty),
      enableInteraction: false,
    );
    await controller.addLineLayer(
      _outlinesSource,
      "ruvia-areas-outline",
      LineLayerProperties(lineColor: primary, lineWidth: 2),
      filter: _ofType(RuviaMapAreaType.regular),
      enableInteraction: false,
    );
    await controller.addLineLayer(
      _outlinesSource,
      "ruvia-areas-faulty-outline",
      LineLayerProperties(lineColor: error, lineWidth: 2, lineDasharray: [2, 1.5]),
      filter: _ofType(RuviaMapAreaType.faulty),
      enableInteraction: false,
    );
    await controller.addSymbolLayer(
      _areaLabelsSource,
      "ruvia-area-labels",
      SymbolLayerProperties(
        textField: [Expressions.get, "label"],
        textFont: const [RuviaAreaMap.labelFont],
        textSize: 13,
        textColor: ink,
        textHaloColor: surface,
        textHaloWidth: 2,
        textMaxWidth: 8,
      ),
      enableInteraction: false,
    );
    await controller.addCircleLayer(
      _pointsSource,
      "ruvia-points",
      CircleLayerProperties(circleRadius: 10, circleColor: error, circleOpacity: 0.16, circleStrokeColor: error, circleStrokeWidth: 2),
      enableInteraction: false,
    );
    // Stop places come before a trip's ends and its vehicle, which show above them.
    await controller.addCircleLayer(
      _markersSource,
      "ruvia-stop-places",
      CircleLayerProperties(
        circleRadius: _byStopPlaceKind(_stopPlaceRadius, _virtualStopPlaceRadius),
        circleColor: _byStopPlaceKind(stop, surface),
        circleStrokeColor: _byStopPlaceKind(surface, stop),
        circleStrokeWidth: _byStopPlaceKind(2, 3),
      ),
      filter: _ofMarkerTypes(_stopPlaceTypes),
      enableInteraction: false,
    );
    await controller.addSymbolLayer(
      _markersSource,
      "ruvia-stop-place-signs",
      SymbolLayerProperties(
        textField: "H",
        textFont: const [RuviaAreaMap.labelFont],
        textSize: 12,
        textColor: onStop,
        textAllowOverlap: true,
        textIgnorePlacement: true,
      ),
      filter: _ofMarkerType(RuviaMapMarkerType.stopPlace),
      enableInteraction: false,
    );
    // Hundreds of stop places can crowd a map: where their names would overlap, the map
    // leaves some out until it is zoomed in.
    await controller.addSymbolLayer(
      _markersSource,
      "ruvia-stop-place-labels",
      SymbolLayerProperties(
        textField: [Expressions.get, "label"],
        textFont: const [RuviaAreaMap.labelFont],
        textSize: 12,
        textColor: ink,
        textHaloColor: surface,
        textHaloWidth: 2,
        textAnchor: "left",
        textOffset: [
          Expressions.literal,
          [1.1, 0],
        ],
      ),
      filter: [
        "all",
        _ofMarkerTypes(_stopPlaceTypes),
        const [Expressions.has, "label"],
      ],
      enableInteraction: false,
    );
    await controller.addCircleLayer(
      _markersSource,
      "ruvia-markers",
      CircleLayerProperties(circleRadius: RuviaSize.stop / 2, circleColor: _byMarkerType(green, ink), circleStrokeColor: surface, circleStrokeWidth: 3),
      filter: _ofMarkerTypes(const [RuviaMapMarkerType.pickUp, RuviaMapMarkerType.dropOff]),
      enableInteraction: false,
    );
    await controller.addCircleLayer(
      _markersSource,
      "ruvia-markers-centre",
      CircleLayerProperties(circleRadius: 3, circleColor: surface),
      filter: _ofMarkerType(RuviaMapMarkerType.dropOff),
      enableInteraction: false,
    );
    // The vehicle comes last, so it shows above a stop it reaches.
    await controller.addCircleLayer(
      _markersSource,
      "ruvia-vehicle",
      CircleLayerProperties(circleRadius: RuviaSize.vehicle / 2, circleColor: gold, circleStrokeColor: surface, circleStrokeWidth: 3),
      filter: _ofMarkerType(RuviaMapMarkerType.vehicle),
      enableInteraction: false,
    );
    await controller.addCircleLayer(
      _markersSource,
      "ruvia-vehicle-centre",
      CircleLayerProperties(circleRadius: 3, circleColor: ink),
      filter: _ofMarkerType(RuviaMapMarkerType.vehicle),
      enableInteraction: false,
    );
    await controller.addSymbolLayer(
      _markersSource,
      "ruvia-marker-labels",
      SymbolLayerProperties(
        textField: [Expressions.get, "label"],
        textFont: const [RuviaAreaMap.labelFont],
        textSize: 13,
        textColor: ink,
        textHaloColor: surface,
        textHaloWidth: 2,
        textAnchor: "left",
        textOffset: [
          Expressions.literal,
          [1.1, 0],
        ],
        // A dispatcher must see every vehicle's plate, even where two vehicles meet.
        textAllowOverlap: true,
        textIgnorePlacement: true,
      ),
      filter: [
        "all",
        const [Expressions.has, "label"],
        _ofMarkerTypes(_stopPlaceTypes, matching: false),
      ],
      enableInteraction: false,
    );
    if (!mounted) return;
    _styleLoaded = true;
    // Shapes that came while the layers were being added are shown now.
    final changed = !listEquals(areas, widget.areas) || !listEquals(points, widget.points) || !listEquals(markers, widget.markers);
    await (changed ? _showShapes() : _frame(controller));
    // The styles write names in English where the data has them, such as „Germany“.
    // Last, so that the shapes show even where a map could not change its names.
    await controller.setMapLanguage(language);
  }

  Future<void> _showShapes({bool frame = true}) async {
    final controller = _controller!;
    await controller.setGeoJsonSource(_maskSource, maskFeatureCollection(widget.areas));
    await controller.setGeoJsonSource(_areasSource, areasFeatureCollection(widget.areas));
    await controller.setGeoJsonSource(_outlinesSource, outlinesFeatureCollection(widget.areas));
    await controller.setGeoJsonSource(_areaLabelsSource, areaLabelsFeatureCollection(widget.areas));
    await controller.setGeoJsonSource(_pointsSource, pointsFeatureCollection(widget.points));
    await controller.setGeoJsonSource(_markersSource, markersFeatureCollection(widget.markers));
    if (frame || !_framed) await _frame(controller);
  }

  Future<void> _frame(MapLibreMapController controller) async {
    if (!widget.framesShapes) return;
    final bounds = boundsOf(widget.areas, widget.points, markers: widget.markers);
    if (bounds == null) return;
    _framed = true;
    // A box with no size would zoom in as far as the map goes.
    final single = bounds.southwest == bounds.northeast;
    final right = _framePadding.right + _labelRoom(widget.markers);
    await controller.moveCamera(
      single
          ? CameraUpdate.newLatLngZoom(bounds.southwest, _streetZoom)
          : CameraUpdate.newLatLngBounds(bounds, left: _framePadding.left, top: _framePadding.top, right: right, bottom: _framePadding.bottom),
    );
  }

  // The longest label decides, so a stop name framed at the right edge stays whole.
  static double _labelRoom(List<RuviaMapMarker> markers) {
    final longest = markers.fold(0, (longest, marker) => max(longest, marker.label?.length ?? 0));
    if (longest == 0) return 0;

    return (longest * _labelCharacterWidth + _labelGap).clamp(_labelMinWidth, _labelMaxWidth);
  }

  void _reportCenter(Function(RuviaMapPoint, double) onCenterIdle) {
    final position = _controller?.cameraPosition;
    if (position == null) return;
    onCenterIdle(RuviaMapPoint(latitude: position.target.latitude, longitude: position.target.longitude), position.zoom);
  }

  static List<Object> _ofType(RuviaMapAreaType type) => [
    "==",
    ["get", "type"],
    type.name,
  ];

  static List<Object> _byMarkerType(Object pickUp, Object dropOff) => [
    "match",
    ["get", "type"],
    RuviaMapMarkerType.dropOff.name,
    dropOff,
    pickUp,
  ];

  static List<Object> _ofMarkerType(RuviaMapMarkerType type) => [
    "==",
    ["get", "type"],
    type.name,
  ];

  static const List<RuviaMapMarkerType> _stopPlaceTypes = [RuviaMapMarkerType.stopPlace, RuviaMapMarkerType.virtualStopPlace];

  /// Whether a marker is one of [types], or with [matching] false, none of them.
  static List<Object> _ofMarkerTypes(List<RuviaMapMarkerType> types, {bool matching = true}) => [
    "match",
    ["get", "type"],
    [for (final type in types) type.name],
    matching,
    !matching,
  ];

  static List<Object> _byStopPlaceKind(Object stopPlace, Object virtualStopPlace) => [
    "match",
    ["get", "type"],
    RuviaMapMarkerType.virtualStopPlace.name,
    virtualStopPlace,
    stopPlace,
  ];
}
