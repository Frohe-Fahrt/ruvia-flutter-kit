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
