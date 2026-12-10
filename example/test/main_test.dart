import "package:flutter_test/flutter_test.dart";
import "package:mocktail/mocktail.dart";
import "package:ruvia_kit/ruvia_kit.dart";
import "package:ruvia_kit_example/main.dart";

class MockSignInRepo extends Mock implements SignInRepo {}

class MockGraphqlService extends Mock implements GraphqlService {}

void main() {
  late MockSignInRepo signInRepo;
  late MockGraphqlService graphqlService;

  setUp(() {
    signInRepo = MockSignInRepo();
    graphqlService = MockGraphqlService();
    when(() => signInRepo.graphqlService).thenReturn(graphqlService);
    when(() => graphqlService.sessionChanges).thenAnswer((_) => const Stream.empty());
  });

  testWidgets("shows the sign-in screen without a stored session", (tester) async {
    when(() => graphqlService.restoreSession()).thenAnswer((_) async => null);

    await tester.pumpWidget(ExampleApp(signInRepo: signInRepo));
    await tester.pumpAndSettle();

    expect(find.byType(SignInScreen), findsOneWidget);
  });

  testWidgets("shows who is signed in with a stored session", (tester) async {
    when(() => graphqlService.restoreSession()).thenAnswer((_) async => _session());
    when(() => signInRepo.me()).thenAnswer((_) async => const User(id: "u-1", email: "christian.froh+fahrgast@googlemail.com", name: "Paula Fahrgast"));

    await tester.pumpWidget(ExampleApp(signInRepo: signInRepo));
    await tester.pumpAndSettle();

    expect(find.text("Paula Fahrgast\nchristian.froh+fahrgast@googlemail.com"), findsOneWidget);
  });
}

Session _session() =>
    Session(accessToken: "access-1", accessTokenExpiresAt: DateTime(2026, 12, 10, 10, 15), refreshToken: "refresh-1", expiresAt: DateTime(2027, 2, 8, 10));
