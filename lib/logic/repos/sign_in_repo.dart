import "package:ruvia_kit/logic/models/session.dart";
import "package:ruvia_kit/logic/models/user.dart";
import "package:ruvia_kit/logic/services/graphql_service.dart";

/// Sign-in by a one-time code sent by email, sign-out, and who is signed in.
class SignInRepo {
  final GraphqlService graphqlService;

  SignInRepo(this.graphqlService);

  /// Sends a six-digit code to [email]; returns until when it is valid.
  Future<DateTime> requestSignInCode({required String email}) async {
    const String mutation = """
      mutation RequestSignInCode(\$input: RequestSignInCodeInput!) {
        requestSignInCode(input: \$input) { expiresAt }
      }
    """;
    try {
      final result = await graphqlService.performMutation(
        mutation,
        variables: {
          "input": {"email": email.trim()},
        },
      );
      return DateTime.parse(result.data!["requestSignInCode"]["expiresAt"]).toLocal();
    } catch (error) {
      rethrow;
    }
  }

  /// Signs in with the [code] sent to [email] and returns the new session.
  Future<Session> signIn({required String email, required String code}) async {
    const String mutation = """
      mutation SignIn(\$input: SignInInput!) {
        signIn(input: \$input) {
          session { accessToken accessTokenExpiresAt refreshToken expiresAt }
        }
      }
    """;
    try {
      final result = await graphqlService.performMutation(
        mutation,
        variables: {
          "input": {"email": email.trim(), "code": code.trim()},
        },
      );
      return Session.fromMap(result.data!["signIn"]["session"]);
    } catch (error) {
      rethrow;
    }
  }

  /// Signs the current session out on the server; its tokens stop working at once.
  Future<bool> signOut() async {
    const String mutation = """
      mutation SignOut {
        signOut { signedOutAt }
      }
    """;
    try {
      final result = await graphqlService.performMutation(mutation);
      return result.data?["signOut"]?["signedOutAt"] != null;
    } catch (error) {
      rethrow;
    }
  }

  /// The signed-in user.
  Future<User> me() async {
    const String query = """
      query Me {
        me { id email name }
      }
    """;
    try {
      final result = await graphqlService.performQuery(query);
      return User.fromMap(result.data!["me"]);
    } catch (error) {
      rethrow;
    }
  }
}
