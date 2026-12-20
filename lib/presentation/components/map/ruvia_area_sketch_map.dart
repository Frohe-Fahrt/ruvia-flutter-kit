import "dart:math";

import "package:flutter/foundation.dart";
import "package:flutter/material.dart";
import "package:maplibre_gl/maplibre_gl.dart";
import "package:ruvia_kit/config/ruvia_colors.dart";
import "package:ruvia_kit/config/ruvia_dimensions.dart";
import "package:ruvia_kit/logic/models/ruvia_area_sketch.dart";
import "package:ruvia_kit/presentation/components/map/ruvia_area_map.dart";
import "package:ruvia_kit/presentation/components/map/ruvia_map_area.dart";
import "package:ruvia_kit/presentation/components/map/ruvia_map_attribution.dart";
import "package:ruvia_kit/presentation/components/map/ruvia_map_geojson.dart";
import "package:ruvia_kit/presentation/components/map/ruvia_map_zoom_buttons.dart";
import "package:ruvia_kit/presentation/components/map/ruvia_sketch_geojson.dart";

/// A map to draw an area on, point by point: it shows [sketch] with a handle on each point
/// and in the middle of each side, and tells what the user did. The map changes nothing
/// itself; the caller changes the sketch and passes it back.
///
/// - A click on the map, off the handles, is [onMapTap].
/// - A click on a point is [onVertexTap], the first point of the line being drawn too.
/// - Dragging a point reports [onVertexMoved] at every step.
/// - A click on the middle of a side is [onMidpointTap]; dragging it is [onMidpointTap]
///   at the start, then [onVertexMoved] of the new point.
///
/// [guides] show dashed and muted under the sketch, such as an area to trace over or
/// the areas beside it, each with its label in its middle, a faulty one in error, such
/// as an area the sketch must not overlap; [problems] show as rings in error. The map
/// frames the sketch and the guides when its style has loaded, else shows Germany, and
/// moves to [focus] whenever it changes. Its
/// style follows the theme as `RuviaAreaMap`'s does. It fills its constraints, and the
/// mouse wheel zooms it, so it belongs where no page scrolls around it, such as a dialog.
/// In a browser its credit is folded behind an (i), as on `RuviaAreaMap`.
class RuviaAreaSketchMap extends StatefulWidget {
  /// Whether the map runs in a browser; tests set it to see the web's map.
  @visibleForTesting
  static bool debugRunsOnWeb = kIsWeb;

  final RuviaAreaSketch sketch;
  final RuviaSketchVertex? selected;
  final List<RuviaMapArea> guides;
  final List<RuviaMapPoint> problems;

  /// Whether the sketch has a problem: its surfaces and lines show in error.
  final bool faulty;
  final RuviaMapPoint? focus;
  final Function(RuviaMapPoint point) onMapTap;
  final Function(RuviaSketchVertex vertex) onVertexTap;
  final Function(RuviaSketchVertex vertex, RuviaMapPoint point) onVertexMoved;

  /// The middle of the side that starts at [after] was tapped, or started to move, at [point].
  final Function(RuviaSketchVertex after, RuviaMapPoint point) onMidpointTap;

  const RuviaAreaSketchMap({
    super.key,
    required this.sketch,
    this.selected,
    this.guides = const [],
    this.problems = const [],
    this.faulty = false,
    this.focus,
    required this.onMapTap,
    required this.onVertexTap,
    required this.onVertexMoved,
    required this.onMidpointTap,
  });

  @override
  State<RuviaAreaSketchMap> createState() => _RuviaAreaSketchMapState();
}

class _RuviaAreaSketchMapState extends State<RuviaAreaSketchMap> {
  static const String _guidesSource = "ruvia-sketch-guides";
  static const String _guideLabelsSource = "ruvia-sketch-guide-labels";
  static const String _areasSource = "ruvia-sketch-areas";
  static const String _linesSource = "ruvia-sketch-lines";
  static const String _problemsSource = "ruvia-sketch-problems";
  static const String _handlesSource = "ruvia-sketch-handles";
  static const CameraPosition _germany = CameraPosition(target: LatLng(51.16, 10.45), zoom: 5);

  /// The zoom of a town and the villages around it.
  static const double _townZoom = 13;
  static const EdgeInsets _framePadding = EdgeInsets.fromLTRB(RuviaSpacing.space8, RuviaSpacing.space8, RuviaSpacing.space8, RuviaSpacing.space8 * 2);

  MapLibreMapController? _controller;
  bool _styleLoaded = false;
  Brightness? _brightness;
  RuviaMapPoint? _cursor;

  /// The new point a dragged midpoint became, until the drag ends.
  RuviaSketchVertex? _insertedByDrag;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final brightness = Theme.of(context).brightness;
    // A new theme loads another style, which drops the sources until it has loaded.
    if (_brightness != null && _brightness != brightness) _styleLoaded = false;
    _brightness = brightness;
  }

  @override
  void didUpdateWidget(RuviaAreaSketchMap oldWidget) {
    super.didUpdateWidget(oldWidget);
    final focus = widget.focus;
    if (_styleLoaded && focus != null && focus != oldWidget.focus) {
      _controller?.animateCamera(CameraUpdate.newLatLngZoom(LatLng(focus.latitude, focus.longitude), _townZoom));
    }
    if (!widget.sketch.isDrawing) _cursor = null;
    final changed =
        widget.sketch != oldWidget.sketch ||
        widget.selected != oldWidget.selected ||
        widget.faulty != oldWidget.faulty ||
        !listEquals(widget.guides, oldWidget.guides) ||
        !listEquals(widget.problems, oldWidget.problems);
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
          // In a browser the map is an element of the page, and Flutter would give it a stop of
          // Tab that shows no ring and does nothing: no key moves the map. Its buttons are the stops.
          ExcludeFocus(
            child: MapLibreMap(
              styleString: dark ? RuviaAreaMap.darkStyle : RuviaAreaMap.lightStyle,
              initialCameraPosition: _germany,
              minMaxZoomPreference: const MinMaxZoomPreference(null, 18),
              onMapCreated: _onMapCreated,
              onStyleLoadedCallback: _onStyleLoaded,
              onMapClick: (point, latLng) => widget.onMapTap(_point(latLng)),
              rotateGesturesEnabled: false,
              tiltGesturesEnabled: false,
              zoomGesturesEnabled: true,
              // Points are set with clicks: two quick ones are two points, not a zoom.
              doubleClickZoomEnabled: false,
              compassEnabled: false,
              logoEnabled: false,
              annotationOrder: const [],
              // In a browser the kit credits the map itself, folded behind an (i).
              attributionEnabled: !RuviaAreaSketchMap.debugRunsOnWeb,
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
          if (RuviaAreaSketchMap.debugRunsOnWeb)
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
    controller.onFeatureDrag.add(_onFeatureDrag);
    controller.onMapMouseMove.add(_onMouseMove);
  }

  // MapLibre calls it only once onMapCreated has handed over the controller.
  Future<void> _onStyleLoaded() async {
    final controller = _controller!;
    // The layers take their colours once, here, from the theme's final colours, as
    // RuviaAreaMap's do.
    final colors = Theme.of(context).brightness == Brightness.dark ? RuviaColors.dark : RuviaColors.light;
    final primary = colors.primary.toHexStringRGB();
    final error = colors.error.toHexStringRGB();
    final muted = colors.inkMuted.toHexStringRGB();
    final mint = colors.mint.toHexStringRGB();
    final surface = colors.surface.toHexStringRGB();
    final language = Localizations.maybeLocaleOf(context)?.languageCode ?? "de";

    await controller.addGeoJsonSource(_guidesSource, areasFeatureCollection(widget.guides));
    await controller.addGeoJsonSource(_guideLabelsSource, areaLabelsFeatureCollection(widget.guides));
    await controller.addGeoJsonSource(_areasSource, _areas());
    await controller.addGeoJsonSource(_linesSource, _lines());
    await controller.addGeoJsonSource(_problemsSource, pointsFeatureCollection(widget.problems));
    await controller.addGeoJsonSource(_handlesSource, _handles());
    await controller.addFillLayer(
      _guidesSource,
      "ruvia-sketch-guides-fill",
      FillLayerProperties(fillColor: _byType(muted, error), fillOpacity: _byType(0.06, 0.10)),
      enableInteraction: false,
    );
    await controller.addLineLayer(
      _guidesSource,
      "ruvia-sketch-guides-outline",
      LineLayerProperties(lineColor: _byType(muted, error), lineWidth: 2, lineDasharray: [3, 2]),
      enableInteraction: false,
    );
    await controller.addSymbolLayer(
      _guideLabelsSource,
      "ruvia-sketch-guide-labels",
      SymbolLayerProperties(
        textField: [Expressions.get, "label"],
        textFont: const [RuviaAreaMap.labelFont],
        textSize: 13,
        textColor: muted,
        textHaloColor: surface,
        textHaloWidth: 2,
        textMaxWidth: 8,
      ),
      enableInteraction: false,
    );
    await controller.addFillLayer(
      _areasSource,
      "ruvia-sketch-areas-fill",
      FillLayerProperties(fillColor: _byType(primary, error), fillOpacity: _byType(0.16, 0.10)),
      enableInteraction: false,
    );
    // A sketch is regular or faulty, never timed.
    for (final type in const [RuviaMapAreaType.regular, RuviaMapAreaType.faulty]) {
      final faulty = type == RuviaMapAreaType.faulty;
      await controller.addLineLayer(
        _linesSource,
        "ruvia-sketch-line-${type.name}",
        LineLayerProperties(lineColor: faulty ? error : primary, lineWidth: 2.5, lineDasharray: faulty ? [2, 1.5] : null),
        filter: _all([_ofType(type), _ofKind("line")]),
        enableInteraction: false,
      );
    }
    await controller.addLineLayer(
      _linesSource,
      "ruvia-sketch-cursor",
      LineLayerProperties(lineColor: primary, lineWidth: 1.5, lineDasharray: [2, 2]),
      filter: _ofKind("cursor"),
      enableInteraction: false,
    );
    await controller.addCircleLayer(
      _problemsSource,
      "ruvia-sketch-problems",
      CircleLayerProperties(circleRadius: 12, circleColor: error, circleOpacity: 0.16, circleStrokeColor: error, circleStrokeWidth: 2.5),
      enableInteraction: false,
    );
    await controller.addCircleLayer(
      _handlesSource,
      "ruvia-sketch-midpoints",
      CircleLayerProperties(circleRadius: 4.5, circleColor: surface, circleStrokeColor: primary, circleStrokeWidth: 2, circleOpacity: 0.9),
      filter: _ofKind(RuviaSketchHandleKind.midpoint.name),
      enableInteraction: false,
    );
    await controller.addCircleLayer(
      _handlesSource,
      "ruvia-sketch-vertices",
      CircleLayerProperties(circleRadius: 6.5, circleColor: surface, circleStrokeColor: primary, circleStrokeWidth: 2.5),
      filter: _ofKind(RuviaSketchHandleKind.vertex.name),
      enableInteraction: false,
    );
    await controller.addCircleLayer(
      _handlesSource,
      "ruvia-sketch-start",
      CircleLayerProperties(circleRadius: 9, circleColor: mint, circleStrokeColor: primary, circleStrokeWidth: 2.5),
      filter: _ofKind(RuviaSketchHandleKind.start.name),
      enableInteraction: false,
    );
    await controller.addCircleLayer(
      _handlesSource,
      "ruvia-sketch-selected-halo",
      CircleLayerProperties(circleRadius: 14, circleColor: primary, circleOpacity: 0.18),
      filter: _ofKind(RuviaSketchHandleKind.selected.name),
      enableInteraction: false,
    );
    await controller.addCircleLayer(
      _handlesSource,
      "ruvia-sketch-selected",
      CircleLayerProperties(circleRadius: 8, circleColor: primary, circleStrokeColor: surface, circleStrokeWidth: 2.5),
      filter: _ofKind(RuviaSketchHandleKind.selected.name),
      enableInteraction: false,
    );
    // One invisible layer above the handles takes every click and drag, larger than they
    // look so a finger finds them, a point's more than a side's middle.
    await controller.addCircleLayer(
      _handlesSource,
      "ruvia-sketch-handles-hit",
      CircleLayerProperties(
        circleRadius: [
          "match",
          ["get", "kind"],
          RuviaSketchHandleKind.midpoint.name,
          10,
          16,
        ],
        circleOpacity: 0,
      ),
      enableInteraction: true,
    );
    if (!mounted) return;
    _styleLoaded = true;
    await _showShapes();
    await _frame(controller);
    // Last, so that the shapes show even where a map could not change its names.
    await controller.setMapLanguage(language);
  }

  Future<void> _showShapes() async {
    final controller = _controller!;
    await controller.setGeoJsonSource(_guidesSource, areasFeatureCollection(widget.guides));
    await controller.setGeoJsonSource(_guideLabelsSource, areaLabelsFeatureCollection(widget.guides));
    await controller.setGeoJsonSource(_areasSource, _areas());
    await controller.setGeoJsonSource(_linesSource, _lines());
    await controller.setGeoJsonSource(_problemsSource, pointsFeatureCollection(widget.problems));
    await controller.setGeoJsonSource(_handlesSource, _handles());
  }

  Future<void> _frame(MapLibreMapController controller) async {
    final focus = widget.focus;
    final bounds = boundsOf(widget.guides, sketchPoints(widget.sketch));
    if (bounds == null) {
      if (focus != null) await controller.moveCamera(CameraUpdate.newLatLngZoom(LatLng(focus.latitude, focus.longitude), _townZoom));
      return;
    }
    // A box with no size would zoom in as far as the map goes.
    final single = bounds.southwest == bounds.northeast;
    await controller.moveCamera(
      single
          ? CameraUpdate.newLatLngZoom(bounds.southwest, _townZoom)
          : CameraUpdate.newLatLngBounds(bounds, left: _framePadding.left, top: _framePadding.top, right: _framePadding.right, bottom: _framePadding.bottom),
    );
  }

  void _onFeatureTapped(Point<double> point, LatLng latLng, String id, String layerId, Annotation? annotation) {
    final handle = sketchHandleOf(id);
    if (handle == null) return;
    if (!handle.midpoint) {
      widget.onVertexTap(handle.vertex);
      return;
    }
    widget.onMidpointTap(handle.vertex, _midpoint(handle.vertex) ?? _point(latLng));
  }

  void _onFeatureDrag(Point<double> point, LatLng origin, LatLng current, LatLng delta, String id, Annotation? annotation, DragEventType eventType) {
    final handle = sketchHandleOf(id);
    if (handle == null) return;
    final at = _point(current);
    if (!handle.midpoint) {
      widget.onVertexMoved(handle.vertex, at);
      return;
    }
    if (eventType == DragEventType.start) {
      widget.onMidpointTap(handle.vertex, at);
      _insertedByDrag = RuviaSketchVertex(part: handle.vertex.part, index: handle.vertex.index + 1);
      return;
    }
    final inserted = _insertedByDrag;
    if (inserted != null) widget.onVertexMoved(inserted, at);
    if (eventType == DragEventType.end) _insertedByDrag = null;
  }

  void _onMouseMove(Point<double> point, LatLng latLng) {
    if (!_styleLoaded || !widget.sketch.isDrawing) return;
    _cursor = _point(latLng);
    _controller?.setGeoJsonSource(_linesSource, _lines());
  }

  RuviaMapPoint? _midpoint(RuviaSketchVertex after) {
    final parts = widget.sketch.parts;
    if (after.part >= parts.length) return null;
    final points = parts[after.part].points;
    if (after.index >= points.length) return null;
    final from = points[after.index];
    final to = points[(after.index + 1) % points.length];

    return RuviaMapPoint(latitude: (from.latitude + to.latitude) / 2, longitude: (from.longitude + to.longitude) / 2);
  }

  Map<String, dynamic> _areas() => sketchAreasFeatureCollection(widget.sketch, faulty: widget.faulty);

  Map<String, dynamic> _lines() => sketchLinesFeatureCollection(widget.sketch, faulty: widget.faulty, cursor: _cursor);

  Map<String, dynamic> _handles() => sketchHandlesFeatureCollection(widget.sketch, selected: widget.selected);

  static RuviaMapPoint _point(LatLng latLng) => RuviaMapPoint(latitude: latLng.latitude, longitude: latLng.longitude);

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

  static List<Object> _ofKind(String kind) => [
    "==",
    ["get", "kind"],
    kind,
  ];

  static List<Object> _all(List<Object> filters) => ["all", ...filters];
}
