import "package:equatable/equatable.dart";

/// A railway station whose trains RUVIA reads: its EVA number, the 7 digits Deutsche Bahn
/// knows it by, and its name.
class TrainStation extends Equatable {
  final String evaNumber;
  final String name;

  const TrainStation({required this.evaNumber, required this.name});

  static TrainStation fromMap(Map<String, dynamic> map) {
    return TrainStation(evaNumber: map["evaNumber"], name: map["name"]);
  }

  /// The station as the API's `TrainStationInput` takes it.
  Map<String, dynamic> toJson() => {"evaNumber": evaNumber, "name": name};

  @override
  List<Object?> get props => [evaNumber, name];
}
