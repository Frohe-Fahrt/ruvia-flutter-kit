import "package:ruvia_kit/logic/models/legal_text.dart";
import "package:ruvia_kit/logic/services/graphql_service.dart";

/// The installation's legal texts, which every API answers without a session.
class LegalTextRepo {
  /// The fields of a legal text, for the app's own operations on legal texts too.
  static const String legalTextFragment = r"""
    fragment LegalTextFields on LegalText {
      id kind version url body publishedAt
    }
  """;

  final GraphqlService graphqlService;

  LegalTextRepo(this.graphqlService);

  /// The current version of each kind published, imprint, privacy notice, conditions of
  /// carriage and accessibility statement in that order; a kind not published yet is
  /// left out.
  Future<List<LegalText>> legalTexts() async {
    const String query =
        r"""
      query LegalTexts {
        legalTexts { ...LegalTextFields }
      }
    """ +
        legalTextFragment;
    try {
      final result = await graphqlService.performQuery(query, operationName: "LegalTexts");
      return [for (var node in result.data!["legalTexts"]) LegalText.fromMap(node)];
    } catch (error) {
      rethrow;
    }
  }
}
