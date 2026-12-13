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
  late LoginCubit cubit;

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
    cubit = LoginCubit(mainCubit: mainCubit);
  });

  tearDown(() async {
    await cubit.close();
    await viewerCubit.close();
  });

  group("requestSignInCode", () {
    test("keeps the trimmed email and until when the code is valid", () async {
      final expiresAt = DateTime(2026, 12, 10, 10, 10);
      when(() => authRepo.requestSignInCode("  a@b.de ")).thenAnswer((_) async => expiresAt);

      final sent = await cubit.requestSignInCode("  a@b.de ");

      expect(sent, isTrue);
      expect(cubit.state.email, "a@b.de");
      expect(cubit.state.codeExpiresAt, expiresAt);
      expect(cubit.state.loadingId, "");
    });

    test("shows the loading id while the code is on its way", () async {
      final answer = Completer<DateTime>();
      when(() => authRepo.requestSignInCode(any())).thenAnswer((_) => answer.future);

      final request = cubit.requestSignInCode("a@b.de");

      expect(cubit.state.loadingId, "requestingCode");
      answer.complete(DateTime(2026, 12, 10, 10, 10));
      await request;
      expect(cubit.state.loadingId, "");
    });

    test("sends no second request while the first is on its way", () async {
      final answer = Completer<DateTime>();
      when(() => authRepo.requestSignInCode(any())).thenAnswer((_) => answer.future);

      final first = cubit.requestSignInCode("a@b.de");
      final second = await cubit.requestSignInCode("a@b.de");
      answer.complete(DateTime(2026, 12, 10, 10, 10));
      await first;

      expect(second, isFalse);
      verify(() => authRepo.requestSignInCode("a@b.de")).called(1);
    });

    test("marks a refused email as invalid", () async {
      when(() => authRepo.requestSignInCode(any())).thenThrow(const ValidationError("invalid", field: "email"));

      expect(await cubit.requestSignInCode("nope"), isFalse);
      expect(cubit.state.errorType, SignInErrorType.invalidEmail);
      expect(cubit.state.codeExpiresAt, isNull);
    });

    test("says how long to wait after too many codes", () async {
      when(() => authRepo.requestSignInCode(any())).thenThrow(const TooManyRequestsError("slow down", retryAfter: 1740));

      expect(await cubit.requestSignInCode("a@b.de"), isFalse);
      expect(cubit.state.errorType, SignInErrorType.tooManyRequests);
      expect(cubit.state.retryAfter, 1740);
    });

    test("says when the email could not be sent", () async {
      when(() => authRepo.requestSignInCode(any())).thenThrow(const EmailDeliveryError("rejected"));

      expect(await cubit.requestSignInCode("a@b.de"), isFalse);
      expect(cubit.state.errorType, SignInErrorType.emailNotSent);
    });

    test("says when there is no connection", () async {
      when(() => authRepo.requestSignInCode(any())).thenThrow(const NetworkError("offline"));

      expect(await cubit.requestSignInCode("a@b.de"), isFalse);
      expect(cubit.state.errorType, SignInErrorType.noConnection);
    });

    test("clears an earlier error when asking again", () async {
      when(() => authRepo.requestSignInCode(any())).thenThrow(const TooManyRequestsError("slow down", retryAfter: 60));
      await cubit.requestSignInCode("a@b.de");
      when(() => authRepo.requestSignInCode(any())).thenAnswer((_) async => DateTime(2026, 12, 10, 10, 10));

      await cubit.requestSignInCode("a@b.de");

      expect(cubit.state.errorType, isNull);
      expect(cubit.state.retryAfter, isNull);
    });

    test("forwards an unexpected error to the observer", () async {
      final observer = RecordingBlocObserver();
      final previousObserver = Bloc.observer;
      Bloc.observer = observer;
      addTearDown(() => Bloc.observer = previousObserver);
      const error = UnhandledError("boom");
      when(() => authRepo.requestSignInCode(any())).thenThrow(error);

      expect(await cubit.requestSignInCode("a@b.de"), isFalse);
      expect(cubit.state.loadingId, "");
      expect(observer.errors, contains(error));
    });
  });

  group("signInWithPassword", () {
    test("starts the session, loads the viewer and marks the app signed in", () async {
      when(() => authRepo.signInWithPassword(username: "erikakrueger", password: "sonnig-ahorn-27")).thenAnswer((_) async => _session());
      when(() => viewerRepo.me()).thenAnswer((_) async => _driver());

      expect(await cubit.signInWithPassword(username: "erikakrueger", password: "sonnig-ahorn-27"), isTrue);

      verify(() => graphqlService.startSession(_session())).called(1);
      verify(() => mainCubit.updateAuthenticated(value: true)).called(1);
      expect(viewerCubit.state.viewer, _driver());
      expect(cubit.state.loadingId, "");
    });

    test("signs in without a network to load the viewer", () async {
      when(
        () => authRepo.signInWithPassword(
          username: any(named: "username"),
          password: any(named: "password"),
        ),
      ).thenAnswer((_) async => _session());
      when(() => viewerRepo.me()).thenThrow(const NetworkError("offline"));

      expect(await cubit.signInWithPassword(username: "erikakrueger", password: "sonnig-ahorn-27"), isTrue);

      verify(() => mainCubit.updateAuthenticated(value: true)).called(1);
      expect(viewerCubit.state.viewer, isNull);
    });

    test("shows the loading id while the password is checked", () async {
      final answer = Completer<Session>();
      when(
        () => authRepo.signInWithPassword(
          username: any(named: "username"),
          password: any(named: "password"),
        ),
      ).thenAnswer((_) => answer.future);
      when(() => viewerRepo.me()).thenAnswer((_) async => _driver());

      final signIn = cubit.signInWithPassword(username: "erikakrueger", password: "sonnig-ahorn-27");

      expect(cubit.state.loadingId, "signingIn");
      answer.complete(_session());
      await signIn;
      expect(cubit.state.loadingId, "");
    });

    test("sends no second request while the first is checked", () async {
      final answer = Completer<Session>();
      when(
        () => authRepo.signInWithPassword(
          username: any(named: "username"),
          password: any(named: "password"),
        ),
      ).thenAnswer((_) => answer.future);
      when(() => viewerRepo.me()).thenAnswer((_) async => _driver());

      final first = cubit.signInWithPassword(username: "erikakrueger", password: "sonnig-ahorn-27");
      final second = await cubit.signInWithPassword(username: "erikakrueger", password: "sonnig-ahorn-27");
      final code = await cubit.requestSignInCode("a@b.de");
      answer.complete(_session());
      await first;

      expect(second, isFalse);
      expect(code, isFalse);
      verify(() => authRepo.signInWithPassword(username: "erikakrueger", password: "sonnig-ahorn-27")).called(1);
      verifyNever(() => authRepo.requestSignInCode(any()));
    });

    test("marks refused credentials and stays signed out", () async {
      when(
        () => authRepo.signInWithPassword(
          username: any(named: "username"),
          password: any(named: "password"),
        ),
      ).thenThrow(const InvalidCredentialsError("wrong"));

      expect(await cubit.signInWithPassword(username: "erikakrueger", password: "sonnig-ahorn-28"), isFalse);

      expect(cubit.state.errorType, SignInErrorType.invalidCredentials);
      expect(cubit.state.loadingId, "");
      verifyNever(() => graphqlService.startSession(any()));
      verifyNever(() => mainCubit.updateAuthenticated(value: any(named: "value")));
    });

    test("says how long a locked username waits", () async {
      when(
        () => authRepo.signInWithPassword(
          username: any(named: "username"),
          password: any(named: "password"),
        ),
      ).thenThrow(const TooManyRequestsError("locked", retryAfter: 1800));

      expect(await cubit.signInWithPassword(username: "erikakrueger", password: "sonnig-ahorn-27"), isFalse);

      expect(cubit.state.errorType, SignInErrorType.passwordLocked);
      expect(cubit.state.retryAfter, 1800);
    });

    test("says when there is no connection", () async {
      when(
        () => authRepo.signInWithPassword(
          username: any(named: "username"),
          password: any(named: "password"),
        ),
      ).thenThrow(const NetworkError("offline"));

      expect(await cubit.signInWithPassword(username: "erikakrueger", password: "sonnig-ahorn-27"), isFalse);

      expect(cubit.state.errorType, SignInErrorType.noConnection);
    });

    test("forwards an unexpected error to the observer", () async {
      final observer = RecordingBlocObserver();
      final previousObserver = Bloc.observer;
      Bloc.observer = observer;
      addTearDown(() => Bloc.observer = previousObserver);
      const error = UnhandledError("boom");
      when(
        () => authRepo.signInWithPassword(
          username: any(named: "username"),
          password: any(named: "password"),
        ),
      ).thenThrow(error);

      expect(await cubit.signInWithPassword(username: "erikakrueger", password: "sonnig-ahorn-27"), isFalse);

      expect(cubit.state.loadingId, "");
      expect(observer.errors, contains(error));
    });
  });

  group("updateUsesPassword", () {
    test("switches to the password and back", () {
      cubit.updateUsesPassword(value: true);
      expect(cubit.state.usesPassword, isTrue);

      cubit.updateUsesPassword(value: false);
      expect(cubit.state.usesPassword, isFalse);
    });

    test("hides the error of the other way", () async {
      when(() => authRepo.requestSignInCode(any())).thenThrow(const TooManyRequestsError("slow down", retryAfter: 60));
      await cubit.requestSignInCode("a@b.de");

      cubit.updateUsesPassword(value: true);

      expect(cubit.state.errorType, isNull);
      expect(cubit.state.retryAfter, isNull);
    });
  });

  group("clearError", () {
    test("hides the error", () async {
      when(() => authRepo.requestSignInCode(any())).thenThrow(const NetworkError("offline"));
      await cubit.requestSignInCode("a@b.de");

      cubit.clearError();

      expect(cubit.state.errorType, isNull);
    });
  });
}

Session _session() =>
    Session(accessToken: "access-1", accessTokenExpiresAt: DateTime(2026, 12, 13, 10, 15), refreshToken: "refresh-1", expiresAt: DateTime(2027, 2, 11, 10));

User _driver() => const User(id: "u-2", name: "Erika Krüger", username: "erikakrueger", roles: [Role.driver]);
