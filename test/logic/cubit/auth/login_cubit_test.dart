import "dart:async";

import "package:bloc/bloc.dart";
import "package:flutter_test/flutter_test.dart";
import "package:mocktail/mocktail.dart";
import "package:ruvia_kit/ruvia_kit.dart";

import "../../../helpers/recording_bloc_observer.dart";

class MockAuthRepo extends Mock implements AuthRepo {}

class MockMainCubit extends Mock implements RuviaMainCubit {}

void main() {
  late MockAuthRepo authRepo;
  late MockMainCubit mainCubit;
  late LoginCubit cubit;

  setUp(() {
    authRepo = MockAuthRepo();
    mainCubit = MockMainCubit();
    when(() => mainCubit.authRepo).thenReturn(authRepo);
    cubit = LoginCubit(mainCubit: mainCubit);
  });

  tearDown(() => cubit.close());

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

  group("clearError", () {
    test("hides the error", () async {
      when(() => authRepo.requestSignInCode(any())).thenThrow(const NetworkError("offline"));
      await cubit.requestSignInCode("a@b.de");

      cubit.clearError();

      expect(cubit.state.errorType, isNull);
    });
  });
}
