import "package:flutter_test/flutter_test.dart";
import "package:ruvia_kit/ruvia_kit.dart";

void main() {
  group("fromMap", () {
    test("reads the station's EVA number and name", () {
      expect(TrainStation.fromMap({"evaNumber": "8010267", "name": "Parchim"}), const TrainStation(evaNumber: "8010267", name: "Parchim"));
    });
  });

  group("toJson", () {
    test("writes the fields the API's input takes", () {
      expect(const TrainStation(evaNumber: "8010267", name: "Parchim").toJson(), {"evaNumber": "8010267", "name": "Parchim"});
    });
  });
}
