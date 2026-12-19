import "package:ruvia_kit/logic/models/nearby_stop_place.dart";
import "package:ruvia_kit/logic/services/graphql_service.dart";

/// The stop places near a place, which the passenger API and the portal's API answer.
class StopPlaceRepo {
  /// The fields of a stop place, for the app's own operations on stop places too.
  static const String stopPlaceFragment = r"""
    fragment StopPlaceFields on StopPlace {
      id name kind nationalId latitude longitude connectionBufferMinutes
    }
  """;

  final GraphqlService graphqlService;

  StopPlaceRepo(this.graphqlService);

  /// Up to five stop places a passenger at [latitude] and [longitude] can walk to for a
  /// trip with the on-demand service [onDemandServiceId], the shortest walk first; none
  /// for a service that runs door to door.
  Future<List<NearbyStopPlace>> nearbyStopPlaces(String onDemandServiceId, double latitude, double longitude) async {
    const String query =
        r"""
      query NearbyStopPlaces($onDemandServiceId: ID!, $latitude: Float!, $longitude: Float!) {
        nearbyStopPlaces(onDemandServiceId: $onDemandServiceId, latitude: $latitude, longitude: $longitude) {
          stopPlace { ...StopPlaceFields }
          walkMetres
          walkSeconds
        }
      }
    """ +
        stopPlaceFragment;
    try {
      final result = await graphqlService.performQuery(
        query,
        operationName: "NearbyStopPlaces",
        variables: {"onDemandServiceId": onDemandServiceId, "latitude": latitude, "longitude": longitude},
      );
      return [for (var node in result.data!["nearbyStopPlaces"]) NearbyStopPlace.fromMap(node)];
    } catch (error) {
      rethrow;
    }
  }
}
