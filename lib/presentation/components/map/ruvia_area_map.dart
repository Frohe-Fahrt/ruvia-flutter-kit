import "dart:async";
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
import "package:ruvia_kit/presentation/components/map/ruvia_route_arrow.dart";
import "package:ruvia_kit/presentation/components/map/ruvia_vehicle_badge.dart";

/// A map of OpenFreeMap (Positron, or Fiord in the dark theme), with its names in the
/// app's language where the map data has them, that draws [areas] as outlines on the
/// map as it is, with the map around them dimmed (a faulty area as a surface in error,
/// cutting out nothing; a timed one as a surface in gold with a dashed outline) and the label of each in its middle, [points] as rings and
/// [markers] as the dots of a trip's pick-up and drop-off and vehicles as badges with a
/// car on them, pointed the way each goes where it has a heading (of many, calm, warning
/// or alert by how each does), each with its label to its right where it has
/// one (a vehicle's always; of the pick-ups and drop-offs, where they overlap, the
/// first's), and the signs of stop places below them, with their names where
/// there is room, [routes] as lines below the markers with arrows that point the way
/// each goes, and frames all of them
/// above the map data's attribution in its bottom right, again whenever they change, or
/// only when [frameKey] changes; a single place is framed at street level. With nothing
/// to frame, or when it [framesShapes] not, it shows [center] at street level, or
/// Germany. Zoom buttons sit in its top right corner. A tap on a marker with an id hands
/// the id to [onMarkerTap]; in a browser the pointer turns into a hand over one. With a
/// [markerGlide], a marker with an id that moves glides to its new place.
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
  final List<RuviaMapRoute> routes;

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

  /// Called with a marker's id when the marker is tapped; markers without an id take no
  /// tap.
  final Function(String id)? onMarkerTap;

  /// When longer than zero, a marker with an id that moves less than [glideMaxMetres]
  /// glides there from where it shows, in a straight line at an even pace over this
  /// time, so a vehicle that reports where it is every few seconds drives across the map
  /// instead of jumping. A move that comes during a glide glides on from where the
  /// marker is then. A longer move jumps, and so does every marker while the system
  /// turns animations off, as for people whom motion disturbs.
  final Duration markerGlide;

  /// The longest move a marker glides: farther, it would cross the map where no road
  /// goes.
  static const double glideMaxMetres = 2000;

  const RuviaAreaMap({
    super.key,
    this.areas = const [],
    this.points = const [],
    this.markers = const [],
    this.routes = const [],
    this.center,
    this.onCenterIdle,
    this.fillsScreen = false,
    this.frameKey,
    this.framesShapes = true,
    this.onMarkerTap,
    this.markerGlide = Duration.zero,
  });

  @override
  State<RuviaAreaMap> createState() => _RuviaAreaMapState();
}

/// A marker's way from where it showed to where it is, started at [startedAt] of the
/// glide timer's time.
class _Glide {
  final double fromLatitude;
  final double fromLongitude;
  final double toLatitude;
  final double toLongitude;
  final Duration startedAt;

  const _Glide({required this.fromLatitude, required this.fromLongitude, required this.toLatitude, required this.toLongitude, required this.startedAt});

  /// The share of the way done at [elapsed] of a glide that lasts [duration], from 0 to 1;
  /// a glide lives only while [RuviaAreaMap.markerGlide] is longer than zero.
  double shareAt(Duration elapsed, Duration duration) => ((elapsed - startedAt).inMicroseconds / duration.inMicroseconds).clamp(0.0, 1.0);

  bool endsTo(double latitude, double longitude) => toLatitude == latitude && toLongitude == longitude;
}

/// What the map shows, each kind in sources of its own.
enum _ShapeKind { areas, points, markers, routes }

class _RuviaAreaMapState extends State<RuviaAreaMap> {
  static const String _maskSource = "ruvia-areas-mask";
  static const String _areasSource = "ruvia-areas";
  static const String _outlinesSource = "ruvia-area-outlines";
  static const String _areaLabelsSource = "ruvia-area-labels";
  static const String _pointsSource = "ruvia-points";
  static const String _markersSource = "ruvia-markers";
  static const String _routesSource = "ruvia-routes";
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

  /// A vehicle is a badge with a car on it, so it reads as a vehicle among the map's
  /// places and a trip's stops. Of many, one that runs as planned is the smallest; one
  /// that deviates or is in trouble is larger, on a wide halo of its colour, which finds
  /// the eye among them; a ride's own vehicle is the largest.
  static const double _calmVehicleDiameter = 24;
  static const double _flaggedVehicleDiameter = 26;
  static const double _rideVehicleDiameter = 28;
  static const double _vehicleHaloRadius = 20;
  static const double _vehicleHaloOpacity = 0.28;
  static const List<RuviaMapMarkerType> _vehicleTypes = [
    RuviaMapMarkerType.vehicleCalm,
    RuviaMapMarkerType.vehicle,
    RuviaMapMarkerType.vehicleWarning,
    RuviaMapMarkerType.vehicleAlert,
  ];

  /// A vehicle's label starts beyond its badge and the badge's tip, wherever it points.
  static const double _vehicleLabelOffset = 1.7;

  /// A marker that takes taps does so on all of a vehicle's badge with its outline, so a
  /// mouse or a finger finds it.
  static const String _markerHitsLayer = "ruvia-marker-hits";
  static const double _markerHitRadius = 16;

  /// How far the theme's scrim dims the map outside the areas: enough to set them
  /// apart, little enough to read the places around them. Fiord's navy needs more.
  static const double _maskOpacityLight = 0.22;
  static const double _maskOpacityDark = 0.45;

  /// A timed area's gold shows through enough to set it apart from the area around it,
  /// and leaves the streets below it readable. Its outline is in ink: gold alone is too
  /// light on the light map to see its edge.
  static const double _timedFillOpacity = 0.28;

  /// A road route is a solid line on a band of the surface that sets it off the roads
  /// below it. A straight line is dotted: dots of its width, with gaps of two and a half
  /// widths.
  static const double _routeWidth = 6;
  static const double _routeBandWidth = 10;
  static const double _straightRouteWidth = 4;
  static const double _straightRouteBandWidth = 7;

  /// A route's arrows: arrowheads in the route colour outlined in the surface's, wider
  /// than the line, every 80 px along it. They and the vehicles' badges are drawn for
  /// screens of up to three pixels a point.
  static const String _routeArrowImage = "ruvia-route-arrow";
  static const int _imagePixelRatio = 3;
  static const double _routeArrowSpacing = 80;

  /// A glide shows its markers' way about ten times a second: smooth for a vehicle at
  /// street level, and no more work for the browser than that needs. A timer steps it,
  /// not a ticker: a ticker has Flutter draw the whole page anew at every frame of the
  /// screen, up to 120 times a second, while only the map's markers move.
  static const Duration _glideStep = Duration(milliseconds: 100);

  MapLibreMapController? _controller;
  bool _styleLoaded = false;
  bool _framed = false;
  Brightness? _brightness;

  Timer? _glideTimer;
  final Map<String, _Glide> _glides = {};
  Duration _glideElapsed = Duration.zero;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final brightness = Theme.of(context).brightness;
    // A new theme loads another style, which drops the sources until it has loaded.
    if (_brightness != null && _brightness != brightness) _styleLoaded = false;
    _brightness = brightness;
  }

  @override
  void dispose() {
    _glideTimer?.cancel();
    super.dispose();
  }

  @override
  void didUpdateWidget(RuviaAreaMap oldWidget) {
    super.didUpdateWidget(oldWidget);
    final glideEnded = _glideMarkers(oldWidget.markers);
    final changed = _changedShapes(oldWidget.areas, oldWidget.points, oldWidget.markers, oldWidget.routes);
    final reframe = widget.frameKey == null ? changed.isNotEmpty : widget.frameKey != oldWidget.frameKey;
    if (glideEnded) changed.add(_ShapeKind.markers);
    if (_styleLoaded && (changed.isNotEmpty || reframe)) _showShapes(changed, frame: reframe);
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
          // In a browser the map is an element of the page, and Flutter would give it a stop of
          // Tab that shows no ring and does nothing: no key moves the map. Its buttons are the stops.
          ExcludeFocus(
            child: MapLibreMap(
              styleString: dark ? RuviaAreaMap.darkStyle : RuviaAreaMap.lightStyle,
              initialCameraPosition: center == null ? _germany : CameraPosition(target: LatLng(center.latitude, center.longitude), zoom: _streetZoom),
              minMaxZoomPreference: const MinMaxZoomPreference(null, 18),
              onMapCreated: _onMapCreated,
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

  void _onMapCreated(MapLibreMapController controller) {
    _controller = controller;
    controller.onFeatureTapped.add(_onFeatureTapped);
  }

  void _onFeatureTapped(Point<double> point, LatLng latLng, String id, String layerId, Annotation? annotation) {
    if (layerId != _markerHitsLayer) return;
    widget.onMarkerTap?.call(id);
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
    final routes = widget.routes;

    await controller.addGeoJsonSource(_maskSource, maskFeatureCollection(areas));
    await controller.addGeoJsonSource(_areasSource, areasFeatureCollection(areas));
    await controller.addGeoJsonSource(_outlinesSource, outlinesFeatureCollection(areas));
    await controller.addGeoJsonSource(_areaLabelsSource, areaLabelsFeatureCollection(areas));
    await controller.addGeoJsonSource(_pointsSource, pointsFeatureCollection(points));
    await controller.addGeoJsonSource(_markersSource, markersFeatureCollection(_shownMarkers()));
    await controller.addGeoJsonSource(_routesSource, routesFeatureCollection(routes));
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
    await controller.addFillLayer(
      _areasSource,
      "ruvia-areas-timed-fill",
      FillLayerProperties(fillColor: gold, fillOpacity: _timedFillOpacity),
      filter: _ofType(RuviaMapAreaType.timed),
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
    await controller.addLineLayer(
      _outlinesSource,
      "ruvia-areas-timed-outline",
      LineLayerProperties(lineColor: ink, lineWidth: 2, lineDasharray: [3, 2]),
      filter: _ofType(RuviaMapAreaType.timed),
      enableInteraction: false,
    );
    await _addRouteLayers(controller, colors);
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
    // Vehicles come last, so they show above a stop they reach; of many, those that run as
    // planned stay below the trip's vehicle, those that deviate show above it.
    await _addVehicleImages(controller, colors);
    await _addVehicleLayers(controller, RuviaMapMarkerType.vehicleCalm, "ruvia-vehicles-calm");
    await _addVehicleLayers(controller, RuviaMapMarkerType.vehicle, "ruvia-vehicle");
    await _addVehicleLayers(controller, RuviaMapMarkerType.vehicleWarning, "ruvia-vehicles-warning", halo: gold);
    await _addVehicleLayers(controller, RuviaMapMarkerType.vehicleAlert, "ruvia-vehicles-alert", halo: error);
    // Where the labels of a trip's stops would overlap a vehicle's or each other's, the map
    // leaves out those of later stops until it is zoomed in.
    await controller.addSymbolLayer(
      _markersSource,
      "ruvia-trip-labels",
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
        symbolSortKey: [Expressions.get, "order"],
      ),
      filter: [
        "all",
        const [Expressions.has, "label"],
        _ofMarkerTypes(_tripTypes),
      ],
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
          [_vehicleLabelOffset, 0],
        ],
        // A dispatcher must see every vehicle's plate, even where two vehicles meet; other
        // labels make room for it.
        textAllowOverlap: true,
      ),
      filter: [
        "all",
        const [Expressions.has, "label"],
        _ofMarkerTypes([..._stopPlaceTypes, ..._tripTypes], matching: false),
      ],
      enableInteraction: false,
    );
    // Above every marker, unseen: the one layer that takes taps.
    await controller.addCircleLayer(
      _markersSource,
      _markerHitsLayer,
      const CircleLayerProperties(circleRadius: _markerHitRadius, circleOpacity: 0),
      filter: const [Expressions.has, "tappable"],
      enableInteraction: true,
    );
    if (!mounted) return;
    _styleLoaded = true;
    // Shapes that came while the layers were being added are shown now.
    final changed = _changedShapes(areas, points, markers, routes);
    await (changed.isNotEmpty ? _showShapes(changed) : _frame(controller));
    // The styles write names in English where the data has them, such as „Germany“.
    // Last, so that the shapes show even where a map could not change its names.
    await controller.setMapLanguage(language);
  }

  // A new style drops the images, so each style gets the badges and cars in its theme's
  // colours: of each vehicle type a plain badge, a pointed one and its car.
  Future<void> _addVehicleImages(MapLibreMapController controller, RuviaColors colors) async {
    for (final type in _vehicleTypes) {
      final (:fill, :car) = vehicleBadgeColors(type, colors);
      for (final pointed in const [false, true]) {
        await controller.addImage(
          _vehicleBadgeImage(type, pointed: pointed),
          vehicleBadgePng(fill: fill, outline: colors.surface, diameter: _vehicleDiameter(type), pointed: pointed, pixelRatio: _imagePixelRatio),
          false,
          _imagePixelRatio.toDouble(),
        );
      }
      await controller.addImage(_vehicleCarImage(type), vehicleCarPng(color: car, pixelRatio: _imagePixelRatio), false, _imagePixelRatio.toDouble());
    }
  }

  // The vehicles of [type] as [layerId]: their badges, each turned the way it goes where
  // it has a heading, and upright cars above them; with a [halo], on a halo of it.
  Future<void> _addVehicleLayers(MapLibreMapController controller, RuviaMapMarkerType type, String layerId, {String? halo}) async {
    if (halo != null) {
      await controller.addCircleLayer(
        _markersSource,
        "$layerId-halo",
        CircleLayerProperties(circleRadius: _vehicleHaloRadius, circleColor: halo, circleOpacity: _vehicleHaloOpacity),
        filter: _ofMarkerType(type),
        enableInteraction: false,
      );
    }
    await controller.addSymbolLayer(
      _markersSource,
      layerId,
      SymbolLayerProperties(
        iconImage: [
          "case",
          const ["has", "heading"],
          _vehicleBadgeImage(type, pointed: true),
          _vehicleBadgeImage(type, pointed: false),
        ],
        iconRotate: const [
          "coalesce",
          ["get", "heading"],
          0,
        ],
        iconRotationAlignment: "map",
        // Every vehicle shows, even where two meet, and the base map keeps its names
        // beside it: making room for a badge's square would hide most towns where
        // vehicles drive.
        iconAllowOverlap: true,
        iconIgnorePlacement: true,
      ),
      filter: _ofMarkerType(type),
      enableInteraction: false,
    );
    await controller.addSymbolLayer(
      _markersSource,
      "$layerId-car",
      SymbolLayerProperties(iconImage: _vehicleCarImage(type), iconAllowOverlap: true, iconIgnorePlacement: true),
      filter: _ofMarkerType(type),
      enableInteraction: false,
    );
  }

  static double _vehicleDiameter(RuviaMapMarkerType type) => switch (type) {
    RuviaMapMarkerType.vehicle => _rideVehicleDiameter,
    RuviaMapMarkerType.vehicleWarning || RuviaMapMarkerType.vehicleAlert => _flaggedVehicleDiameter,
    _ => _calmVehicleDiameter,
  };

  static String _vehicleBadgeImage(RuviaMapMarkerType type, {required bool pointed}) => "ruvia-${type.name}-badge${pointed ? "-pointed" : ""}";

  static String _vehicleCarImage(RuviaMapMarkerType type) => "ruvia-${type.name}-car";

  // Only the kinds that changed: a vehicle that moved would otherwise send the areas'
  // polygons, much the largest shapes, again at every poll, for MapLibre to cut into
  // tiles anew.
  Future<void> _showShapes(Set<_ShapeKind> kinds, {bool frame = true}) async {
    final controller = _controller!;
    if (kinds.contains(_ShapeKind.areas)) {
      await controller.setGeoJsonSource(_maskSource, maskFeatureCollection(widget.areas));
      await controller.setGeoJsonSource(_areasSource, areasFeatureCollection(widget.areas));
      await controller.setGeoJsonSource(_outlinesSource, outlinesFeatureCollection(widget.areas));
      await controller.setGeoJsonSource(_areaLabelsSource, areaLabelsFeatureCollection(widget.areas));
    }
    if (kinds.contains(_ShapeKind.points)) await controller.setGeoJsonSource(_pointsSource, pointsFeatureCollection(widget.points));
    if (kinds.contains(_ShapeKind.markers)) await controller.setGeoJsonSource(_markersSource, markersFeatureCollection(_shownMarkers()));
    if (kinds.contains(_ShapeKind.routes)) await controller.setGeoJsonSource(_routesSource, routesFeatureCollection(widget.routes));
    if (frame || !_framed) await _frame(controller);
  }

  Future<void> _frame(MapLibreMapController controller) async {
    if (!widget.framesShapes) return;
    final bounds = boundsOf(widget.areas, widget.points, markers: widget.markers, routes: widget.routes);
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

  // Above the areas' outlines and below their labels, so a zone's name stays readable
  // where a route crosses it, and below every marker, so the ends show on the line.
  Future<void> _addRouteLayers(MapLibreMapController controller, RuviaColors colors) async {
    final route = colors.route.toHexStringRGB();
    final surface = colors.surface.toHexStringRGB();
    await controller.addLineLayer(
      _routesSource,
      "ruvia-route-band",
      LineLayerProperties(lineColor: surface, lineWidth: _byRouteType(_routeBandWidth, _straightRouteBandWidth), lineCap: "round", lineJoin: "round"),
      enableInteraction: false,
    );
    await controller.addLineLayer(
      _routesSource,
      "ruvia-route",
      LineLayerProperties(lineColor: route, lineWidth: _routeWidth, lineCap: "round", lineJoin: "round"),
      filter: _ofRouteType(RuviaMapRouteType.road),
      enableInteraction: false,
    );
    // A dash of no length with round caps is a dot as wide as the line.
    await controller.addLineLayer(
      _routesSource,
      "ruvia-route-straight",
      LineLayerProperties(lineColor: route, lineWidth: _straightRouteWidth, lineCap: "round", lineDasharray: [0, 2.5]),
      filter: _ofRouteType(RuviaMapRouteType.straight),
      enableInteraction: false,
    );
    // A new style drops the images, so each style gets the arrow in its theme's colours.
    await controller.addImage(
      _routeArrowImage,
      routeArrowPng(fill: colors.route, outline: colors.surface, pixelRatio: _imagePixelRatio),
      false,
      _imagePixelRatio.toDouble(),
    );
    await controller.addSymbolLayer(
      _routesSource,
      "ruvia-route-arrows",
      const SymbolLayerProperties(
        symbolPlacement: "line",
        symbolSpacing: _routeArrowSpacing,
        iconImage: _routeArrowImage,
        // Upright, an arrow would turn round where the line runs west.
        iconKeepUpright: false,
        iconRotationAlignment: "map",
        iconAllowOverlap: true,
        iconIgnorePlacement: true,
      ),
      enableInteraction: false,
    );
  }

  /// Starts a glide for each marker with an id that moved from where it shows in [oldMarkers]:
  /// a glide on its way to the same place goes on, and a marker that jumps has none.
  /// Answers whether the glides ended here, as none is left, so the markers jump to where
  /// they are.
  bool _glideMarkers(List<RuviaMapMarker> oldMarkers) {
    final glides = <String, _Glide>{};
    if (widget.markerGlide > Duration.zero && !(MediaQuery.maybeDisableAnimationsOf(context) ?? false)) {
      final shown = {for (final marker in oldMarkers) ?marker.id: _shownAt(marker)};
      for (final marker in widget.markers) {
        final id = marker.id;
        final from = shown[id];
        if (id == null || from == null) continue;
        final running = _glides[id];
        if (running != null && running.endsTo(marker.latitude, marker.longitude)) {
          glides[id] = running;
        } else if ((from.latitude != marker.latitude || from.longitude != marker.longitude) && _metresBetween(from, marker) <= RuviaAreaMap.glideMaxMetres) {
          glides[id] = _Glide(
            fromLatitude: from.latitude,
            fromLongitude: from.longitude,
            toLatitude: marker.latitude,
            toLongitude: marker.longitude,
            startedAt: _glideElapsed,
          );
        }
      }
    }
    _glides
      ..clear()
      ..addAll(glides);
    if (_glides.isEmpty) return _stopGliding();
    _glideTimer ??= Timer.periodic(_glideStep, _onGlideStep);
    return false;
  }

  // A timer that falls behind, as in a tab in the background, counts the steps it
  // missed, so the glide keeps its pace and ends on time.
  void _onGlideStep(Timer timer) {
    _glideElapsed = _glideStep * timer.tick;
    final over = _glides.values.every((glide) => glide.shareAt(_glideElapsed, widget.markerGlide) == 1);
    if (over) {
      _glides.clear();
      _stopGliding();
    }
    _showMarkers();
  }

  /// Stops the timer; answers whether it was running.
  bool _stopGliding() {
    final timer = _glideTimer;
    if (timer == null) return false;
    timer.cancel();
    _glideTimer = null;
    _glideElapsed = Duration.zero;
    return true;
  }

  Future<void> _showMarkers() async {
    final controller = _controller;
    if (controller == null || !_styleLoaded) return;
    await controller.setGeoJsonSource(_markersSource, markersFeatureCollection(_shownMarkers()));
  }

  /// [RuviaAreaMap.markers], each gliding one where its glide has brought it.
  List<RuviaMapMarker> _shownMarkers() => [for (final marker in widget.markers) _shownAt(marker)];

  RuviaMapMarker _shownAt(RuviaMapMarker marker) {
    final glide = _glides[marker.id];
    if (glide == null) return marker;
    final share = glide.shareAt(_glideElapsed, widget.markerGlide);
    return RuviaMapMarker(
      latitude: glide.fromLatitude + (glide.toLatitude - glide.fromLatitude) * share,
      longitude: glide.fromLongitude + (glide.toLongitude - glide.fromLongitude) * share,
      type: marker.type,
      label: marker.label,
      id: marker.id,
      heading: marker.heading,
    );
  }

  // Near enough on the scale of a glide: the earth as flat around the two places.
  static double _metresBetween(RuviaMapMarker from, RuviaMapMarker to) {
    const metresPerDegree = 111320.0;
    final north = (to.latitude - from.latitude) * metresPerDegree;
    final east = (to.longitude - from.longitude) * metresPerDegree * cos(from.latitude * pi / 180);
    return sqrt(north * north + east * east);
  }

  Set<_ShapeKind> _changedShapes(List<RuviaMapArea> areas, List<RuviaMapPoint> points, List<RuviaMapMarker> markers, List<RuviaMapRoute> routes) => {
    if (!listEquals(areas, widget.areas)) _ShapeKind.areas,
    if (!listEquals(points, widget.points)) _ShapeKind.points,
    if (!listEquals(markers, widget.markers)) _ShapeKind.markers,
    if (!listEquals(routes, widget.routes)) _ShapeKind.routes,
  };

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
  static const List<RuviaMapMarkerType> _tripTypes = [RuviaMapMarkerType.pickUp, RuviaMapMarkerType.dropOff];

  /// Whether a marker is one of [types], or with [matching] false, none of them.
  static List<Object> _ofMarkerTypes(List<RuviaMapMarkerType> types, {bool matching = true}) => [
    "match",
    ["get", "type"],
    [for (final type in types) type.name],
    matching,
    !matching,
  ];

  static List<Object> _ofRouteType(RuviaMapRouteType type) => [
    "==",
    ["get", "type"],
    type.name,
  ];

  static List<Object> _byRouteType(Object road, Object straight) => [
    "match",
    ["get", "type"],
    RuviaMapRouteType.straight.name,
    straight,
    road,
  ];

  static List<Object> _byStopPlaceKind(Object stopPlace, Object virtualStopPlace) => [
    "match",
    ["get", "type"],
    RuviaMapMarkerType.virtualStopPlace.name,
    virtualStopPlace,
    stopPlace,
  ];
}
