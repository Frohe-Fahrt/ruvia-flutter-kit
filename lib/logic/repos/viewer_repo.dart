import "package:ruvia_kit/logic/models/user.dart";
import "package:ruvia_kit/logic/services/graphql_service.dart";

/// Who is signed in.
class ViewerRepo {
  final GraphqlService graphqlService;

  ViewerRepo(this.graphqlService);

  /// The signed-in user.
  Future<User> me() async {
    const String query = r"""
      query Me {
        me { id email name }
      }
    """;
    try {
      final result = await graphqlService.performQuery(query, operationName: "Me");
      return User.fromMap(result.data!["me"]);
    } catch (error) {
      rethrow;
    }
  }
}
