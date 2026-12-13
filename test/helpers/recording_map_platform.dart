import "dart:async";

import "package:flutter/foundation.dart";
import "package:flutter/gestures.dart";
import "package:flutter/widgets.dart";
import "package:maplibre_gl/maplibre_gl.dart";

/// A layer a map added: its source, its properties as MapLibre takes them, and its filter.
typedef RecordedLayer = ({String sourceId, Map<String, dynamic> properties, dynamic filter});

/// A MapLibre platform for widget tests that creates its view at once, loads a style when
/// the test says so, and records the sources, layers and camera moves the map asks for.
class RecordingMapPlatform extends MapLibrePlatform {
  final Map<String, Map<String, dynamic>> sources = {};
  final Map<String, RecordedLayer> layers = {};
  final List<List<dynamic>> cameraMoves = [];
  final List<String> styles = [];

  /// The languages the map asked the style's labels to be written in, in order.
  final List<String> languages = [];

  /// While set, adding a source waits for it, as a native map answers a moment later.
  Completer<void>? holdSources;
  bool _created = false;

  /// Installs a new platform for every map built until the test ends; returns the
  /// platforms in the order the maps were built.
  static List<RecordingMapPlatform> install(void Function(VoidCallback) addTearDown) {
    final platforms = <RecordingMapPlatform>[];
    final previous = MapLibrePlatform.createInstance;
    MapLibrePlatform.createInstance = () {
      final platform = RecordingMapPlatform();
      platforms.add(platform);
      return platform;
    };
    addTearDown(() => MapLibrePlatform.createInstance = previous);
    return platforms;
  }

  /// Tells the map that its style has loaded, as MapLibre does after `styleString` changed.
  void loadStyle() => onMapStyleLoadedPlatform(null);

  /// Tells the map that its camera came to rest at [position], as after a drag.
  void restCamera(CameraPosition position) => onCameraIdlePlatform(position);

  @override
  Widget buildView(
    Map<String, dynamic> creationParams,
    OnPlatformViewCreatedCallback onPlatformViewCreated,
    Set<Factory<OneSequenceGestureRecognizer>>? gestureRecognizers,
  ) {
    if (!_created) {
      _created = true;
      styles.add(creationParams["styleString"] as String);
      Future.microtask(() => onPlatformViewCreated(1));
    }
    return const SizedBox.expand();
  }

  @override
  Future<void> initPlatform(int id) async {}

  @override
  Future<CameraPosition?> updateMapOptions(Map<String, dynamic> optionsUpdate) async {
    final style = optionsUpdate["styleString"];
    if (style is String) styles.add(style);
    return null;
  }

  @override
  Future<bool?> moveCamera(CameraUpdate cameraUpdate) async {
    cameraMoves.add(cameraUpdate.toJson() as List<dynamic>);
    return true;
  }

  @override
  Future<bool?> animateCamera(CameraUpdate cameraUpdate, {Duration? duration}) async {
    cameraMoves.add(cameraUpdate.toJson() as List<dynamic>);
    return true;
  }

  @override
  Future<void> addGeoJsonSource(String sourceId, Map<String, dynamic> geojson, {String? promoteId}) async {
    await holdSources?.future;
    sources[sourceId] = geojson;
  }

  @override
  Future<void> setGeoJsonSource(String sourceId, Map<String, dynamic> geojson) async => sources[sourceId] = geojson;

  @override
  Future<void> addFillLayer(
    String sourceId,
    String layerId,
    Map<String, dynamic> properties, {
    String? belowLayerId,
    String? sourceLayer,
    double? minzoom,
    double? maxzoom,
    dynamic filter,
    required bool enableInteraction,
  }) async => layers[layerId] = (sourceId: sourceId, properties: properties, filter: filter);

  @override
  Future<void> addLineLayer(
    String sourceId,
    String layerId,
    Map<String, dynamic> properties, {
    String? belowLayerId,
    String? sourceLayer,
    double? minzoom,
    double? maxzoom,
    dynamic filter,
    required bool enableInteraction,
  }) async => layers[layerId] = (sourceId: sourceId, properties: properties, filter: filter);

  @override
  Future<void> addCircleLayer(
    String sourceId,
    String layerId,
    Map<String, dynamic> properties, {
    String? belowLayerId,
    String? sourceLayer,
    double? minzoom,
    double? maxzoom,
    dynamic filter,
    required bool enableInteraction,
  }) async => layers[layerId] = (sourceId: sourceId, properties: properties, filter: filter);

  @override
  Future<void> addSymbolLayer(
    String sourceId,
    String layerId,
    Map<String, dynamic> properties, {
    String? belowLayerId,
    String? sourceLayer,
    double? minzoom,
    double? maxzoom,
    dynamic filter,
    required bool enableInteraction,
  }) async => layers[layerId] = (sourceId: sourceId, properties: properties, filter: filter);

  @override
  Future<void> setMapLanguage(String language) async => languages.add(language);

  @override
  Never noSuchMethod(Invocation invocation) => throw UnimplementedError("RecordingMapPlatform does not answer ${invocation.memberName}.");
}
