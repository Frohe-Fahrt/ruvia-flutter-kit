import "package:equatable/equatable.dart";

/// A place a trip can start or end at, as the API's `Location` gives it: its address on
/// one line and where it is, in WGS 84.
class RuviaPlace extends Equatable {
  final String label;
  final double latitude;
  final double longitude;

  const RuviaPlace({required this.label, required this.latitude, required this.longitude});

  static RuviaPlace fromMap(Map<String, dynamic> map) {
    return RuviaPlace(label: map["label"], latitude: (map["latitude"] as num).toDouble(), longitude: (map["longitude"] as num).toDouble());
  }

  /// The place as the API's `LocationInput` takes it.
  Map<String, dynamic> toJson() => {"label": label, "latitude": latitude, "longitude": longitude};

  RuviaPlace copyWith({String? label, double? latitude, double? longitude}) {
    return RuviaPlace(label: label ?? this.label, latitude: latitude ?? this.latitude, longitude: longitude ?? this.longitude);
  }

  @override
  List<Object?> get props => [label, latitude, longitude];
}
