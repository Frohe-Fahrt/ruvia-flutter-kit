import "dart:async";

import "package:bloc/bloc.dart";
import "package:flutter_test/flutter_test.dart";
import "package:mocktail/mocktail.dart";
import "package:ruvia_kit/ruvia_kit.dart";

import "../../../helpers/recording_bloc_observer.dart";

class MockSignInRepo extends Mock implements SignInRepo {}

class MockGraphqlService extends Mock implements GraphqlService {}

void main() {
  late MockSignInRepo signInRepo;
  late MockGraphqlService graphqlService;
  late StreamController<Session?> sessionChanges;
  late SignInCubit cubit;

  setUpAll(() => registerFallbackValue(_session()));

  setUp(() {
    signInRepo = MockSignInRepo();
    graphqlService = MockGraphqlService();
    sessionChanges = StreamController<Session?>.broadcast();
    when(() => signInRepo.graphqlService).thenReturn(graphqlService);
    when(() => graphqlService.sessionChanges).thenAnswer((_) => sessionChanges.stream);
    when(() => graphqlService.startSession(any())).thenAnswer((_) async {});
    when(() => graphqlService.endSession()).thenAnswer((invocation) async => sessionChanges.add(null));
    cubit = SignInCubit(signInRepo: signInRepo);
  });

  tearDown(() async {
    await cubit.close();
    await sessionChanges.close();
  });

  RecordingBlocObserver recordErrors() {
    final observer = RecordingBlocObserver();
    final previousObserver = Bloc.observer;
    Bloc.observer = observer;
    addTearDown(() => Bloc.observer = previousObserver);
    return observer;
  }

  group("init", () {
    test("signs in with the stored session and loads the user", () async {
      when(() => graphqlService.restoreSession()).thenAnswer((_) async => _session());
      when(() => signInRepo.me()).thenAnswer((_) async => _user());

      await cubit.init();

      expect(cubit.state.sessionChecked, isTrue);
      expect(cubit.state.signedIn, isTrue);
      expect(cubit.state.user, _user());
      expect(cubit.state.loadingId, "");
    });

    test("stays signed out without a stored session", () async {
      when(() => graphqlService.restoreSession()).thenAnswer((_) async => null);

      await cubit.init();

      expect(cubit.state.sessionChecked, isTrue);
      expect(cubit.state.signedIn, isFalse);
      verifyNever(() => signInRepo.me());
    });

    test("stays signed in without a network, without a user yet", () async {
      when(() => graphqlService.restoreSession()).thenAnswer((_) async => _session());
      when(() => signInRepo.me()).thenThrow(const NetworkError("offline"));

      await cubit.init();

      expect(cubit.state.signedIn, isTrue);
      expect(cubit.state.user, isNull);
      expect(cubit.state.loadingId, "");
    });

    test("checks the session even when reading it fails, and forwards the error", () async {
      final observer = recordErrors();
      final error = Exception("keychain locked");
      when(() => graphqlService.restoreSession()).thenThrow(error);

      await cubit.init();

      expect(cubit.state.sessionChecked, isTrue);
      expect(cubit.state.signedIn, isFalse);
      expect(observer.errors, contains(error));
    });
  });

  group("requestCode", () {
    test("moves on to the code with the trimmed email and its expiry", () async {
      final expiresAt = DateTime(2026, 12, 10, 10, 10);
      when(() => signInRepo.requestSignInCode(email: "a@b.de")).thenAnswer((_) async => expiresAt);

      final sent = await cubit.requestCode("  a@b.de ");

      expect(sent, isTrue);
      expect(cubit.state.email, "a@b.de");
      expect(cubit.state.codeExpiresAt, expiresAt);
      expect(cubit.state.codeResent, isFalse);
      expect(cubit.state.loadingId, "");
    });

    test("shows the loading id while the code is on its way", () async {
      final answer = Completer<DateTime>();
      when(() => signInRepo.requestSignInCode(email: any(named: "email"))).thenAnswer((_) => answer.future);

      final request = cubit.requestCode("a@b.de");

      expect(cubit.state.loadingId, "requestingCode");
      answer.complete(DateTime(2026, 12, 10, 10, 10));
      await request;
      expect(cubit.state.loadingId, "");
    });

    test("sends no second request while the first is on its way", () async {
      final answer = Completer<DateTime>();
      when(() => signInRepo.requestSignInCode(email: any(named: "email"))).thenAnswer((_) => answer.future);

      final first = cubit.requestCode("a@b.de");
      final second = await cubit.requestCode("a@b.de");
      answer.complete(DateTime(2026, 12, 10, 10, 10));
      await first;

      expect(second, isFalse);
      verify(() => signInRepo.requestSignInCode(email: "a@b.de")).called(1);
    });

    test("marks a refused email as invalid", () async {
      when(() => signInRepo.requestSignInCode(email: any(named: "email"))).thenThrow(const ValidationError("invalid", field: "email"));

      expect(await cubit.requestCode("nope"), isFalse);
      expect(cubit.state.errorType, SignInErrorType.invalidEmail);
      expect(cubit.state.codeExpiresAt, isNull);
    });

    test("says how long to wait after too many codes", () async {
      when(() => signInRepo.requestSignInCode(email: any(named: "email"))).thenThrow(const TooManyRequestsError("slow down", retryAfter: 1740));

      expect(await cubit.requestCode("a@b.de"), isFalse);
      expect(cubit.state.errorType, SignInErrorType.tooManyRequests);
      expect(cubit.state.retryAfter, 1740);
    });

    test("says when the email could not be sent", () async {
      when(() => signInRepo.requestSignInCode(email: any(named: "email"))).thenThrow(const EmailDeliveryError("rejected"));

      expect(await cubit.requestCode("a@b.de"), isFalse);
      expect(cubit.state.errorType, SignInErrorType.emailNotSent);
    });

    test("says when there is no connection", () async {
      when(() => signInRepo.requestSignInCode(email: any(named: "email"))).thenThrow(const NetworkError("offline"));

      expect(await cubit.requestCode("a@b.de"), isFalse);
      expect(cubit.state.errorType, SignInErrorType.noConnection);
    });

    test("clears an earlier error when asking again", () async {
      when(() => signInRepo.requestSignInCode(email: any(named: "email"))).thenThrow(const NetworkError("offline"));
      await cubit.requestCode("a@b.de");
      when(() => signInRepo.requestSignInCode(email: any(named: "email"))).thenAnswer((_) async => DateTime(2026, 12, 10, 10, 10));

      await cubit.requestCode("a@b.de");

      expect(cubit.state.errorType, isNull);
      expect(cubit.state.retryAfter, isNull);
    });

    test("forwards an unexpected error to the observer", () async {
      final observer = recordErrors();
      const error = UnhandledError("boom");
      when(() => signInRepo.requestSignInCode(email: any(named: "email"))).thenThrow(error);

      expect(await cubit.requestCode("a@b.de"), isFalse);
      expect(cubit.state.loadingId, "");
      expect(observer.errors, contains(error));
    });
  });

  group("resendCode", () {
    test("sends a new code to the same email and says so", () async {
      final later = DateTime(2026, 12, 10, 10, 20);
      when(() => signInRepo.requestSignInCode(email: "a@b.de")).thenAnswer((_) async => DateTime(2026, 12, 10, 10, 10));
      await cubit.requestCode("a@b.de");
      when(() => signInRepo.requestSignInCode(email: "a@b.de")).thenAnswer((_) async => later);

      expect(await cubit.resendCode(), isTrue);
      expect(cubit.state.codeExpiresAt, later);
      expect(cubit.state.codeResent, isTrue);
    });
  });

  group("signIn", () {
    setUp(() async {
      when(() => signInRepo.requestSignInCode(email: "a@b.de")).thenAnswer((_) async => DateTime(2026, 12, 10, 10, 10));
      await cubit.requestCode("a@b.de");
    });

    test("starts the session, signs in and loads the user", () async {
      when(() => signInRepo.signIn(email: "a@b.de", code: "123456")).thenAnswer((_) async => _session());
      when(() => signInRepo.me()).thenAnswer((_) async => _user());

      expect(await cubit.signIn("123456"), isTrue);

      verify(() => graphqlService.startSession(_session())).called(1);
      expect(cubit.state.signedIn, isTrue);
      expect(cubit.state.codeExpiresAt, isNull);
      expect(cubit.state.user, _user());
      expect(cubit.state.loadingId, "");
    });

    test("marks a refused code and stays on the code", () async {
      when(
        () => signInRepo.signIn(
          email: any(named: "email"),
          code: any(named: "code"),
        ),
      ).thenThrow(const InvalidSignInCodeError("wrong"));

      expect(await cubit.signIn("000000"), isFalse);
      expect(cubit.state.errorType, SignInErrorType.invalidCode);
      expect(cubit.state.signedIn, isFalse);
      expect(cubit.state.codeExpiresAt, isNotNull);
      verifyNever(() => graphqlService.startSession(any()));
    });

    test("says when there is no connection", () async {
      when(
        () => signInRepo.signIn(
          email: any(named: "email"),
          code: any(named: "code"),
        ),
      ).thenThrow(const NetworkError("offline"));

      expect(await cubit.signIn("123456"), isFalse);
      expect(cubit.state.errorType, SignInErrorType.noConnection);
    });

    test("checks a code only once while it is on its way", () async {
      final answer = Completer<Session>();
      when(
        () => signInRepo.signIn(
          email: any(named: "email"),
          code: any(named: "code"),
        ),
      ).thenAnswer((_) => answer.future);
      when(() => signInRepo.me()).thenAnswer((_) async => _user());

      final first = cubit.signIn("123456");
      expect(await cubit.signIn("123456"), isFalse);
      answer.complete(_session());
      await first;

      verify(() => signInRepo.signIn(email: "a@b.de", code: "123456")).called(1);
    });

    test("forwards an unexpected error to the observer", () async {
      final observer = recordErrors();
      const error = UnhandledError("boom");
      when(
        () => signInRepo.signIn(
          email: any(named: "email"),
          code: any(named: "code"),
        ),
      ).thenThrow(error);

      expect(await cubit.signIn("123456"), isFalse);
      expect(cubit.state.loadingId, "");
      expect(observer.errors, contains(error));
    });
  });

  group("loadUser", () {
    test("signs out when the API no longer accepts the user", () async {
      when(() => graphqlService.restoreSession()).thenAnswer((_) async => _session());
      when(() => signInRepo.me()).thenThrow(const UnauthenticatedError("not allowed"));

      await cubit.init();
      await pumpEventQueue();

      verify(() => graphqlService.endSession()).called(1);
      expect(cubit.state.signedIn, isFalse);
      expect(cubit.state.errorType, SignInErrorType.sessionExpired);
    });
  });

  group("changeEmail", () {
    test("goes back to the email and keeps it", () async {
      when(() => signInRepo.requestSignInCode(email: "a@b.de")).thenAnswer((_) async => DateTime(2026, 12, 10, 10, 10));
      await cubit.requestCode("a@b.de");

      cubit.changeEmail();

      expect(cubit.state.codeExpiresAt, isNull);
      expect(cubit.state.email, "a@b.de");
    });
  });

  group("clearError", () {
    test("hides the error", () async {
      when(() => signInRepo.requestSignInCode(email: any(named: "email"))).thenThrow(const NetworkError("offline"));
      await cubit.requestCode("a@b.de");

      cubit.clearError();

      expect(cubit.state.errorType, isNull);
    });
  });

  group("signOut", () {
    setUp(() async {
      when(() => graphqlService.restoreSession()).thenAnswer((_) async => _session());
      when(() => signInRepo.me()).thenAnswer((_) async => _user());
      await cubit.init();
    });

    test("signs out on the server and here", () async {
      when(() => signInRepo.signOut()).thenAnswer((_) async => true);

      await cubit.signOut();
      await pumpEventQueue();

      verify(() => graphqlService.endSession()).called(1);
      expect(cubit.state, const SignInState(sessionChecked: true));
    });

    test("signs out here when the server is out of reach", () async {
      when(() => signInRepo.signOut()).thenThrow(const NetworkError("offline"));

      await cubit.signOut();
      await pumpEventQueue();

      verify(() => graphqlService.endSession()).called(1);
      expect(cubit.state, const SignInState(sessionChecked: true));
    });
  });

  group("session changes", () {
    test("sign out with a notice when the session ends without signing out", () async {
      when(() => graphqlService.restoreSession()).thenAnswer((_) async => _session());
      when(() => signInRepo.me()).thenAnswer((_) async => _user());
      await cubit.init();

      sessionChanges.add(null);
      await pumpEventQueue();

      expect(cubit.state, const SignInState(sessionChecked: true, errorType: SignInErrorType.sessionExpired));
    });

    test("leave a signed-out user as they are", () async {
      sessionChanges.add(null);
      await pumpEventQueue();

      expect(cubit.state, const SignInState());
    });
  });
}

Session _session() =>
    Session(accessToken: "access-1", accessTokenExpiresAt: DateTime(2026, 12, 10, 10, 15), refreshToken: "refresh-1", expiresAt: DateTime(2027, 2, 8, 10));

User _user() => const User(id: "u-1", email: "a@b.de", name: "Paula Fahrgast");
