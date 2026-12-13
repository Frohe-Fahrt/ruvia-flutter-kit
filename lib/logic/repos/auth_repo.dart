import "package:ruvia_kit/logic/models/session.dart";
import "package:ruvia_kit/logic/services/graphql_service.dart";

/// Sign-in by a one-time code sent by email or, for drivers, by a username and a
/// password, and sign-out.
class AuthRepo {
  final GraphqlService graphqlService;

  AuthRepo(this.graphqlService);

  /// Sends a six-digit code to [email]; returns until when it is valid.
  Future<DateTime> requestSignInCode(String email) async {
    const String mutation = r"""
      mutation RequestSignInCode($input: RequestSignInCodeInput!) {
        requestSignInCode(input: $input) { expiresAt }
      }
    """;
    try {
      final result = await graphqlService.performMutation(
        mutation,
        variables: {
          "input": {"email": email.trim()},
        },
        operationName: "RequestSignInCode",
      );
      return DateTime.parse(result.data!["requestSignInCode"]["expiresAt"]).toLocal();
    } catch (error) {
      rethrow;
    }
  }

  /// Signs in with the [code] sent to [email] and returns the new session.
  Future<Session> signIn({required String email, required String code}) async {
    const String mutation = r"""
      mutation SignIn($input: SignInInput!) {
        signIn(input: $input) {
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
        operationName: "SignIn",
      );
      return Session.fromMap(result.data!["signIn"]["session"]);
    } catch (error) {
      rethrow;
    }
  }

  /// Signs in with the [username] and [password] the control centre gave and returns the
  /// new session. Only the driver API takes passwords.
  Future<Session> signInWithPassword({required String username, required String password}) async {
    const String mutation = r"""
      mutation SignInWithPassword($input: SignInWithPasswordInput!) {
        signInWithPassword(input: $input) {
          session { accessToken accessTokenExpiresAt refreshToken expiresAt }
        }
      }
    """;
    try {
      final result = await graphqlService.performMutation(
        mutation,
        variables: {
          "input": {"username": username.trim(), "password": password.trim()},
        },
        operationName: "SignInWithPassword",
      );
      return Session.fromMap(result.data!["signInWithPassword"]["session"]);
    } catch (error) {
      rethrow;
    }
  }

  /// Signs the current session out on the server; its tokens stop working at once.
  Future<bool> signOut() async {
    const String mutation = r"""
      mutation SignOut {
        signOut { signedOutAt }
      }
    """;
    try {
      final result = await graphqlService.performMutation(mutation, operationName: "SignOut");
      return result.data?["signOut"]?["signedOutAt"] != null;
    } catch (error) {
      rethrow;
    }
  }
}
