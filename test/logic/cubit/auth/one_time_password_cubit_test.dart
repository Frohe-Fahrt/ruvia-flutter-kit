import "dart:async";

import "package:bloc/bloc.dart";
import "package:flutter_test/flutter_test.dart";
import "package:mocktail/mocktail.dart";
import "package:ruvia_kit/ruvia_kit.dart";

import "../../../helpers/recording_bloc_observer.dart";

class MockAuthRepo extends Mock implements AuthRepo {}

class MockViewerRepo extends Mock implements ViewerRepo {}

class MockGraphqlService extends Mock implements GraphqlService {}

class MockMainCubit extends Mock implements RuviaMainCubit {}

void main() {
  late MockAuthRepo authRepo;
  late MockViewerRepo viewerRepo;
  late MockGraphqlService graphqlService;
  late ViewerCubit viewerCubit;
  late MockMainCubit mainCubit;
  late OneTimePasswordCubit cubit;

  setUpAll(() => registerFallbackValue(_session()));

  setUp(() {
    authRepo = MockAuthRepo();
    viewerRepo = MockViewerRepo();
    graphqlService = MockGraphqlService();
    viewerCubit = ViewerCubit();
    mainCubit = MockMainCubit();
    when(() => mainCubit.authRepo).thenReturn(authRepo);
    when(() => mainCubit.viewerRepo).thenReturn(viewerRepo);
    when(() => mainCubit.viewerCubit).thenReturn(viewerCubit);
    when(() => mainCubit.updateAuthenticated(value: any(named: "value"))).thenAnswer((_) async {});
    when(() => authRepo.graphqlService).thenReturn(graphqlService);
    when(() => graphqlService.startSession(any())).thenAnswer((_) async {});
    cubit = OneTimePasswordCubit(mainCubit: mainCubit)..init(email: "a@b.de", codeExpiresAt: DateTime(2026, 12, 10, 10, 10));
  });

  tearDown(() async {
    await cubit.close();
    await viewerCubit.close();
  });

  RecordingBlocObserver recordErrors() {
    final observer = RecordingBlocObserver();
    final previousObserver = Bloc.observer;
    Bloc.observer = observer;
    addTearDown(() => Bloc.observer = previousObserver);
    return observer;
  }

  group("init", () {
    test("starts afresh for the code sent to the email", () async {
      when(
        () => authRepo.signIn(
          email: any(named: "email"),
          code: any(named: "code"),
        ),
      ).thenThrow(const InvalidSignInCodeError("wrong"));
      await cubit.signIn("000000");

      cubit.init(email: "c@d.de", codeExpiresAt: DateTime(2026, 12, 10, 11));

      expect(cubit.state, OneTimePasswordState(email: "c@d.de", codeExpiresAt: DateTime(2026, 12, 10, 11)));
    });
  });

  group("resendCode", () {
    test("sends a new code to the same email and says so", () async {
      final later = DateTime(2026, 12, 10, 10, 20);
      when(() => authRepo.requestSignInCode("a@b.de")).thenAnswer((_) async => later);

      expect(await cubit.resendCode(), isTrue);
      expect(cubit.state.codeExpiresAt, later);
      expect(cubit.state.codeResent, isTrue);
      expect(cubit.state.loadingId, "");
    });

    test("says how long to wait after too many codes", () async {
      when(() => authRepo.requestSignInCode(any())).thenThrow(const TooManyRequestsError("slow down", retryAfter: 600));

      expect(await cubit.resendCode(), isFalse);
      expect(cubit.state.errorType, SignInErrorType.tooManyRequests);
      expect(cubit.state.retryAfter, 600);
    });

    test("says when the email could not be sent", () async {
      when(() => authRepo.requestSignInCode(any())).thenThrow(const EmailDeliveryError("rejected"));

      expect(await cubit.resendCode(), isFalse);
      expect(cubit.state.errorType, SignInErrorType.emailNotSent);
    });

    test("says when there is no connection", () async {
      when(() => authRepo.requestSignInCode(any())).thenThrow(const NetworkError("offline"));

      expect(await cubit.resendCode(), isFalse);
      expect(cubit.state.errorType, SignInErrorType.noConnection);
    });

    test("forwards an unexpected error to the observer", () async {
      final observer = recordErrors();
      const error = UnhandledError("boom");
      when(() => authRepo.requestSignInCode(any())).thenThrow(error);

      expect(await cubit.resendCode(), isFalse);
      expect(cubit.state.loadingId, "");
      expect(observer.errors, contains(error));
    });
  });

  group("signIn", () {
    test("starts the session, loads the viewer and marks the app signed in", () async {
      when(() => authRepo.signIn(email: "a@b.de", code: "123456")).thenAnswer((_) async => _session());
      when(() => viewerRepo.me()).thenAnswer((_) async => _user());

      expect(await cubit.signIn("123456"), isTrue);

      verify(() => graphqlService.startSession(_session())).called(1);
      verify(() => mainCubit.updateAuthenticated(value: true)).called(1);
      expect(viewerCubit.state.viewer, _user());
      expect(cubit.state.loadingId, "");
    });

    test("leaves no code step behind once signed in", () async {
      when(() => authRepo.signIn(email: "a@b.de", code: "123456")).thenAnswer((_) async => _session());
      when(() => viewerRepo.me()).thenAnswer((_) async => _user());

      await cubit.signIn("123456");

      expect(cubit.state, const OneTimePasswordState());
    });

    test("shows the loading id while the code is checked", () async {
      final answer = Completer<Session>();
      when(
        () => authRepo.signIn(
          email: any(named: "email"),
          code: any(named: "code"),
        ),
      ).thenAnswer((_) => answer.future);
      when(() => viewerRepo.me()).thenAnswer((_) async => _user());

      final signIn = cubit.signIn("123456");

      expect(cubit.state.loadingId, "signingIn");
      answer.complete(_session());
      await signIn;
      expect(cubit.state.loadingId, "");
    });

    test("signs in without a network to load the viewer", () async {
      when(
        () => authRepo.signIn(
          email: any(named: "email"),
          code: any(named: "code"),
        ),
      ).thenAnswer((_) async => _session());
      when(() => viewerRepo.me()).thenThrow(const NetworkError("offline"));

      expect(await cubit.signIn("123456"), isTrue);

      verify(() => mainCubit.updateAuthenticated(value: true)).called(1);
      expect(viewerCubit.state.viewer, isNull);
    });

    test("signs in and forwards an unexpected error while loading the viewer", () async {
      final observer = recordErrors();
      const error = UnhandledError("boom");
      when(
        () => authRepo.signIn(
          email: any(named: "email"),
          code: any(named: "code"),
        ),
      ).thenAnswer((_) async => _session());
      when(() => viewerRepo.me()).thenThrow(error);

      expect(await cubit.signIn("123456"), isTrue);

      verify(() => mainCubit.updateAuthenticated(value: true)).called(1);
      expect(observer.errors, contains(error));
    });

    test("marks a refused code and stays signed out", () async {
      when(
        () => authRepo.signIn(
          email: any(named: "email"),
          code: any(named: "code"),
        ),
      ).thenThrow(const InvalidSignInCodeError("wrong"));

      expect(await cubit.signIn("000000"), isFalse);
      expect(cubit.state.errorType, SignInErrorType.invalidCode);
      verifyNever(() => graphqlService.startSession(any()));
      verifyNever(() => mainCubit.updateAuthenticated(value: any(named: "value")));
    });

    test("says when there is no connection", () async {
      when(
        () => authRepo.signIn(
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
        () => authRepo.signIn(
          email: any(named: "email"),
          code: any(named: "code"),
        ),
      ).thenAnswer((_) => answer.future);
      when(() => viewerRepo.me()).thenAnswer((_) async => _user());

      final first = cubit.signIn("123456");
      expect(await cubit.signIn("123456"), isFalse);
      answer.complete(_session());
      await first;

      verify(() => authRepo.signIn(email: "a@b.de", code: "123456")).called(1);
    });

    test("forwards an unexpected error to the observer", () async {
      final observer = recordErrors();
      const error = UnhandledError("boom");
      when(
        () => authRepo.signIn(
          email: any(named: "email"),
          code: any(named: "code"),
        ),
      ).thenThrow(error);

      expect(await cubit.signIn("123456"), isFalse);
      expect(cubit.state.loadingId, "");
      expect(observer.errors, contains(error));
    });
  });

  group("clearError", () {
    test("hides the error", () async {
      when(
        () => authRepo.signIn(
          email: any(named: "email"),
          code: any(named: "code"),
        ),
      ).thenThrow(const InvalidSignInCodeError("wrong"));
      await cubit.signIn("000000");

      cubit.clearError();

      expect(cubit.state.errorType, isNull);
    });
  });
}

Session _session() =>
    Session(accessToken: "access-1", accessTokenExpiresAt: DateTime(2026, 12, 10, 10, 15), refreshToken: "refresh-1", expiresAt: DateTime(2027, 2, 8, 10));

User _user() => const User(id: "u-1", email: "a@b.de", name: "Paula Fahrgast");
