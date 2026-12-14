import "package:ruvia_kit/ruvia_kit.dart";

/// A made-up service area around Parchim, to show the kit's `RuviaAreaMap`: one area in
/// order and one that crosses itself, with a ring where it does.
const List<RuviaMapArea> demoAreas = [
  RuviaMapArea(
    geometry: {
      "type": "Polygon",
      "coordinates": [
        [
          [11.78, 53.40],
          [11.92, 53.40],
          [11.95, 53.45],
          [11.86, 53.48],
          [11.76, 53.45],
          [11.78, 53.40],
        ],
      ],
    },
  ),
  RuviaMapArea(
    type: RuviaMapAreaType.faulty,
    geometry: {
      "type": "Polygon",
      "coordinates": [
        [
          [11.98, 53.38],
          [12.08, 53.44],
          [12.08, 53.38],
          [11.98, 53.44],
          [11.98, 53.38],
        ],
      ],
    },
  ),
];

/// Where the faulty demo area crosses itself.
const List<RuviaMapPoint> demoPoints = [RuviaMapPoint(latitude: 53.41, longitude: 12.03)];

/// A made-up trip in the demo area: its pick-up, its drop-off and the vehicle on its way,
/// with a stop and a virtual stop near the pick-up.
const List<RuviaMapMarker> demoMarkers = [
  RuviaMapMarker(latitude: 53.431, longitude: 11.829, type: RuviaMapMarkerType.stopPlace, label: "Parchim, Marktplatz"),
  RuviaMapMarker(latitude: 53.424, longitude: 11.842, type: RuviaMapMarkerType.virtualStopPlace, label: "Lindenstraße/Ecke Schulstraße"),
  RuviaMapMarker(latitude: 53.428, longitude: 11.835, type: RuviaMapMarkerType.pickUp),
  RuviaMapMarker(latitude: 53.455, longitude: 11.885, type: RuviaMapMarkerType.dropOff),
  RuviaMapMarker(latitude: 53.416, longitude: 11.872, type: RuviaMapMarkerType.vehicle),
];
