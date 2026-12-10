import "package:flutter/foundation.dart";
import "package:flutter/material.dart";
import "package:maplibre_gl/maplibre_gl.dart";
import "package:ruvia_kit/config/ruvia_colors.dart";
import "package:ruvia_kit/config/ruvia_dimensions.dart";
import "package:ruvia_kit/l10n/ruvia_kit_localizations.dart";
import "package:ruvia_kit/presentation/components/map/ruvia_map_area.dart";
import "package:ruvia_kit/presentation/components/map/ruvia_map_geojson.dart";

/// A map of OpenFreeMap (Positron, or Dark in the dark theme) that draws [areas] as
/// outlined surfaces and [points] as rings, and frames all of them above the map data's
/// attribution in its bottom right. Zoom buttons sit in its top right corner.
///
/// It fills its constraints, so give it a size. On the web the map is
/// maplibre-gl-js, which the plugin loads from unpkg.com, and the mouse wheel scrolls
/// the page around it: the buttons and a double click zoom.
class RuviaAreaMap extends StatefulWidget {
  /// The OpenFreeMap style in the light theme.
  static const String lightStyle = "https://tiles.openfreemap.org/styles/positron";

  /// The OpenFreeMap style in the dark theme.
  static const String darkStyle = "https://tiles.openfreemap.org/styles/dark";

  /// Whether the map runs in a browser; tests set it to see the web's map.
  @visibleForTesting
  static bool debugRunsOnWeb = kIsWeb;

  final List<RuviaMapArea> areas;
  final List<RuviaMapPoint> points;

  const RuviaAreaMap({super.key, this.areas = const [], this.points = const []});

  @override
  State<RuviaAreaMap> createState() => _RuviaAreaMapState();
}

class _RuviaAreaMapState extends State<RuviaAreaMap> {
  static const String _areasSource = "ruvia-areas";
  static const String _outlinesSource = "ruvia-area-outlines";
  static const String _pointsSource = "ruvia-points";
  static const CameraPosition _germany = CameraPosition(target: LatLng(51.16, 10.45), zoom: 5);
  // On the web the attribution is a bar along the bottom. On a map as narrow as a phone
  // it wraps to two lines, about 54 px high with its margin, so an area's lower edge is
  // framed above it.
  static const EdgeInsets _framePadding = EdgeInsets.fromLTRB(RuviaSpacing.space8, RuviaSpacing.space8, RuviaSpacing.space8, RuviaSpacing.space8 * 2);

  MapLibreMapController? _controller;
  bool _styleLoaded = false;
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
    final changed = !listEquals(oldWidget.areas, widget.areas) || !listEquals(oldWidget.points, widget.points);
    if (_styleLoaded && changed) _showShapes();
  }

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    final colors = RuviaColors.of(context);

    return ClipRRect(
      borderRadius: BorderRadius.circular(RuviaRadius.md),
      child: Stack(
        children: [
          MapLibreMap(
            styleString: dark ? RuviaAreaMap.darkStyle : RuviaAreaMap.lightStyle,
            initialCameraPosition: _germany,
            minMaxZoomPreference: const MinMaxZoomPreference(null, 18),
            onMapCreated: (controller) => _controller = controller,
            onStyleLoadedCallback: _onStyleLoaded,
            rotateGesturesEnabled: false,
            tiltGesturesEnabled: false,
            // In a browser the wheel would zoom the map and scroll the page at once.
            zoomGesturesEnabled: !RuviaAreaMap.debugRunsOnWeb,
            doubleClickZoomEnabled: true,
            compassEnabled: false,
            logoEnabled: false,
            annotationOrder: const [],
            attributionButtonPosition: AttributionButtonPosition.bottomRight,
            attributionButtonColor: colors.inkMuted,
          ),
          Positioned(
            top: RuviaSpacing.space3,
            right: RuviaSpacing.space3,
            child: _ZoomButtons(
              onZoomIn: () => _controller?.animateCamera(CameraUpdate.zoomIn()),
              onZoomOut: () => _controller?.animateCamera(CameraUpdate.zoomOut()),
            ),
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
    final colors = Theme.of(context).brightness == Brightness.dark ? RuviaColors.dark : RuviaColors.light;
    final primary = colors.primary.toHexStringRGB();
    final error = colors.error.toHexStringRGB();
    final areas = widget.areas;
    final points = widget.points;

    await controller.addGeoJsonSource(_areasSource, areasFeatureCollection(areas));
    await controller.addGeoJsonSource(_outlinesSource, outlinesFeatureCollection(areas));
    await controller.addGeoJsonSource(_pointsSource, pointsFeatureCollection(points));
    await controller.addFillLayer(
      _areasSource,
      "ruvia-areas-fill",
      FillLayerProperties(fillColor: _byType(primary, error), fillOpacity: _byType(0.16, 0.10)),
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
    await controller.addCircleLayer(
      _pointsSource,
      "ruvia-points",
      CircleLayerProperties(circleRadius: 10, circleColor: error, circleOpacity: 0.16, circleStrokeColor: error, circleStrokeWidth: 2),
      enableInteraction: false,
    );
    if (!mounted) return;
    _styleLoaded = true;
    // Areas or points that came while the layers were being added are shown now.
    final changed = !listEquals(areas, widget.areas) || !listEquals(points, widget.points);
    await (changed ? _showShapes() : _frame(controller));
  }

  Future<void> _showShapes() async {
    final controller = _controller!;
    await controller.setGeoJsonSource(_areasSource, areasFeatureCollection(widget.areas));
    await controller.setGeoJsonSource(_outlinesSource, outlinesFeatureCollection(widget.areas));
    await controller.setGeoJsonSource(_pointsSource, pointsFeatureCollection(widget.points));
    await _frame(controller);
  }

  Future<void> _frame(MapLibreMapController controller) async {
    final bounds = boundsOf(widget.areas, widget.points);
    if (bounds == null) return;
    await controller.moveCamera(
      CameraUpdate.newLatLngBounds(bounds, left: _framePadding.left, top: _framePadding.top, right: _framePadding.right, bottom: _framePadding.bottom),
    );
  }

  static List<Object> _byType(Object regular, Object faulty) => [
    "match",
    ["get", "type"],
    RuviaMapAreaType.faulty.name,
    faulty,
    regular,
  ];

  static List<Object> _ofType(RuviaMapAreaType type) => [
    "==",
    ["get", "type"],
    type.name,
  ];
}

class _ZoomButtons extends StatelessWidget {
  final VoidCallback onZoomIn;
  final VoidCallback onZoomOut;

  const _ZoomButtons({required this.onZoomIn, required this.onZoomOut});

  @override
  Widget build(BuildContext context) {
    final colors = RuviaColors.of(context);
    final l10n = RuviaKitLocalizations.of(context)!;

    return Material(
      color: colors.surface,
      shape: RoundedRectangleBorder(
        side: BorderSide(color: colors.line),
        borderRadius: BorderRadius.circular(RuviaRadius.sm),
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          IconButton(icon: const Icon(Icons.add), color: colors.ink, tooltip: l10n.mapZoomIn, onPressed: onZoomIn),
          SizedBox(
            width: RuviaSize.controlSmall,
            child: Divider(height: 1, thickness: 1, color: colors.line),
          ),
          IconButton(icon: const Icon(Icons.remove), color: colors.ink, tooltip: l10n.mapZoomOut, onPressed: onZoomOut),
        ],
      ),
    );
  }
}
