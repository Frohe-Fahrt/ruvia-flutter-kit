import "dart:async";

import "package:bloc/bloc.dart";
import "package:flutter_test/flutter_test.dart";
import "package:mocktail/mocktail.dart";
import "package:ruvia_kit/ruvia_kit.dart";
import "package:ruvia_kit_example/logic/cubit/main_cubit.dart";

class MockAuthRepo extends Mock implements AuthRepo {}

class MockViewerRepo extends Mock implements ViewerRepo {}

class MockGraphqlService extends Mock implements GraphqlService {}

class RecordingBlocObserver extends BlocObserver {
  final List<Object> errors = [];

  @override
  void onError(BlocBase bloc, Object error, StackTrace stackTrace) {
    errors.add(error);
    super.onError(bloc, error, stackTrace);
  }
}

void main() {
  late MockAuthRepo authRepo;
  late MockViewerRepo viewerRepo;
  late MockGraphqlService graphqlService;
  late StreamController<Session?> sessionChanges;
  late ViewerCubit viewerCubit;
  late MainCubit cubit;

  setUp(() {
    authRepo = MockAuthRepo();
    viewerRepo = MockViewerRepo();
    graphqlService = MockGraphqlService();
    sessionChanges = StreamController<Session?>.broadcast();
    when(() => authRepo.graphqlService).thenReturn(graphqlService);
    when(() => graphqlService.sessionChanges).thenAnswer((_) => sessionChanges.stream);
    when(() => graphqlService.endSession()).thenAnswer((_) async => sessionChanges.add(null));
    viewerCubit = ViewerCubit();
    cubit = MainCubit(authRepo: authRepo, viewerRepo: viewerRepo, viewerCubit: viewerCubit);
  });

  tearDown(() async {
    await cubit.close();
    await viewerCubit.close();
    await sessionChanges.close();
  });

  RecordingBlocObserver recordErrors() {
    final observer = RecordingBlocObserver();
    final previousObserver = Bloc.observer;
    Bloc.observer = observer;
    addTearDown(() => Bloc.observer = previousObserver);
    return observer;
  }

  group("appStarted", () {
    test("signs in with the stored session and loads the viewer", () async {
      when(() => graphqlService.restoreSession()).thenAnswer((_) async => _session());
      when(() => viewerRepo.me()).thenAnswer((_) async => _user());

      await cubit.appStarted();

      expect(cubit.state.authenticated, isTrue);
      expect(viewerCubit.state.viewer, _user());
    });

    test("stays signed out without a stored session", () async {
      when(() => graphqlService.restoreSession()).thenAnswer((_) async => null);

      await cubit.appStarted();

      expect(cubit.state.authenticated, isFalse);
      verifyNever(() => viewerRepo.me());
    });

    test("stays signed in without a network, without a viewer yet", () async {
      when(() => graphqlService.restoreSession()).thenAnswer((_) async => _session());
      when(() => viewerRepo.me()).thenThrow(const NetworkError("offline"));

      await cubit.appStarted();

      expect(cubit.state.authenticated, isTrue);
      expect(viewerCubit.state.viewer, isNull);
    });

    test("signs out with a notice when the API no longer accepts the user", () async {
      when(() => graphqlService.restoreSession()).thenAnswer((_) async => _session());
      when(() => viewerRepo.me()).thenThrow(const UnauthenticatedError("not allowed"));

      await cubit.appStarted();
      await pumpEventQueue();

      verify(() => graphqlService.endSession()).called(1);
      expect(cubit.state, const MainState(authenticated: false, sessionExpired: true));
    });

    test("checks the session even when reading it fails, and forwards the error", () async {
      final observer = recordErrors();
      final error = Exception("keychain locked");
      when(() => graphqlService.restoreSession()).thenThrow(error);

      await cubit.appStarted();

      expect(cubit.state.authenticated, isFalse);
      expect(observer.errors, contains(error));
    });
  });

  group("updateAuthenticated", () {
    test("marks the app signed in and drops the notice of an ended session", () async {
      when(() => graphqlService.restoreSession()).thenAnswer((_) async => _session());
      when(() => viewerRepo.me()).thenThrow(const UnauthenticatedError("not allowed"));
      await cubit.appStarted();
      await pumpEventQueue();

      await cubit.updateAuthenticated(value: true);

      expect(cubit.state, const MainState(authenticated: true));
    });
  });

  group("logout", () {
    setUp(() async {
      when(() => graphqlService.restoreSession()).thenAnswer((_) async => _session());
      when(() => viewerRepo.me()).thenAnswer((_) async => _user());
      await cubit.appStarted();
    });

    test("signs out on the server and here", () async {
      when(() => authRepo.signOut()).thenAnswer((_) async => true);

      await cubit.logout();
      await pumpEventQueue();

      verify(() => authRepo.signOut()).called(1);
      verify(() => graphqlService.endSession()).called(1);
      expect(cubit.state, const MainState(authenticated: false));
      expect(viewerCubit.state.viewer, isNull);
    });

    test("signs out here when the server is out of reach", () async {
      when(() => authRepo.signOut()).thenThrow(const NetworkError("offline"));

      await cubit.logout();
      await pumpEventQueue();

      verify(() => graphqlService.endSession()).called(1);
      expect(cubit.state, const MainState(authenticated: false));
    });
  });

  group("session changes", () {
    test("sign out with a notice when the session ends without logging out", () async {
      when(() => graphqlService.restoreSession()).thenAnswer((_) async => _session());
      when(() => viewerRepo.me()).thenAnswer((_) async => _user());
      await cubit.appStarted();

      sessionChanges.add(null);
      await pumpEventQueue();

      expect(cubit.state, const MainState(authenticated: false, sessionExpired: true));
      expect(viewerCubit.state.viewer, isNull);
    });

    test("leave a signed-out app as it is", () async {
      when(() => graphqlService.restoreSession()).thenAnswer((_) async => null);
      await cubit.appStarted();

      sessionChanges.add(null);
      await pumpEventQueue();

      expect(cubit.state, const MainState(authenticated: false));
    });
  });
}

Session _session() =>
    Session(accessToken: "access-1", accessTokenExpiresAt: DateTime(2026, 12, 10, 10, 15), refreshToken: "refresh-1", expiresAt: DateTime(2027, 2, 8, 10));

User _user() => const User(id: "u-1", email: "christian.froh+fahrgast@googlemail.com", name: "Paula Fahrgast");
